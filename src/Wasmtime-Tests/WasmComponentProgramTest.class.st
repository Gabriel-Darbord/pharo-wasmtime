"
I test WASI 0.2, with the program components/probe of this repository. It tries one thing for each of its arguments, and prints one line about it. So I see what a component gets when nothing is given, and that it gets only that when something is given.

Example:

	WasmComponentProgramTest run: #testNothingIsGiven

Instance variables:
- folder: a folder of this test. It has a file, and the folder 'given', which a program can get
- probe: the compiled program
"
Class {
	#name : 'WasmComponentProgramTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'folder',
		'probe'
	],
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'support' }
WasmComponentProgramTest >> assert: aBlock endsWith: anErrorClass within: aDuration [
	"The other processes go on in the meantime."

	| ticks isOver duration |
	ticks := 0.
	isOver := false.
	[
		[ isOver ] whileFalse: [
				5 milliSeconds wait.
				ticks := ticks + 1 ] ] forkAt: Processor activePriority + 1.
	duration := [ self should: aBlock raise: anErrorClass ] timeToRun.
	isOver := true.
	self assert: duration < aDuration.
	self assert: ticks > 5
]

{ #category : 'support' }
WasmComponentProgramTest >> print: someActions [
	"What the program prints when it is given nothing but its arguments."

	^ self print: someActions with: WasmProgram new
]

{ #category : 'support' }
WasmComponentProgramTest >> print: someActions with: aProgram [

	^ (self probe run: (aProgram
			    arguments: someActions;
			    yourself)) outputText trimRight
]

{ #category : 'support' }
WasmComponentProgramTest >> probe [

	^ probe ifNil: [
			  self needLibrary.
			  probe := WasmComponent fromFile: (self needRepositoryFile: 'components/probe.wasm') ]
]

{ #category : 'support' }
WasmComponentProgramTest >> programOnFolder: aSelector [

	^ WasmProgram new
		  perform: aSelector with: folder / 'given' with: '/data';
		  yourself
]

{ #category : 'support' }
WasmComponentProgramTest >> randomComponent [
	"A component that is no program, but needs an interface of WASI."

	self needLibrary.
	^ WasmComponent fromText: '(component
	(import "wasi:random/random@0.2.0" (instance $random (export "get-random-u64" (func (result u64)))))
	(core func $get (canon lower (func $random "get-random-u64")))
	(core module $code
		(import "" "get" (func $get (result i64)))
		(func (export "run") (result i64) (call $get)))
	(core instance $code (instantiate $code (with "" (instance (export "get" (func $get))))))
	(func (export "run") (result u64) (canon lift (core func $code "run"))))'
]

{ #category : 'running' }
WasmComponentProgramTest >> setUp [

	super setUp.
	folder := FileLocator temp asFileReference / ('wasmtime-component-' , UUID new asString36).
	folder ensureCreateDirectory.
	(folder / 'given') ensureCreateDirectory.
	folder / 'file' writeStreamDo: [ :stream | stream nextPutAll: 'outside' ].
	folder / 'given' / 'file' writeStreamDo: [ :stream | stream nextPutAll: 'inside' ]
]

{ #category : 'running' }
WasmComponentProgramTest >> tearDown [

	folder ifNotNil: [ folder ensureDeleteAll ].
	super tearDown
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testArguments [

	self assert: (self print: #( 'name' 'arguments' )) lines equals: #( 'name: program' 'arguments: 3' ).
	self
		assert: (self
				 print: {
						 'name'.
						 self wideText }
				 with: (WasmProgram new
						  name: 'tool';
						  yourself)) lines
		equals: {
				'name: tool'.
				(self wideText , ': unknown') }
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testClocksAndRandom [

	| lines seconds |
	lines := (self print: #( 'time' 'random' 'random' )) lines.
	seconds := (lines first allButFirst: 'time: ' size) asInteger.
	self assert: (seconds between: DateAndTime now asUnixTime - 60 and: DateAndTime now asUnixTime + 60).
	self assert: lines second size equals: 'random: ' size + 16.
	self deny: lines second equals: lines third
]

{ #category : 'tests' }
WasmComponentProgramTest >> testComponentThatIsNoProgram [

	self needLibrary.
	self should: [ (WasmComponent fromText: '(component)') run: WasmProgram new ] raise: WasmArgumentError
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testEnvironment [

	self
		assert: (self print: #( 'environment' ) with: (WasmProgram new
					  at: 'A' put: '1';
					  at: 'B' put: 'x=y';
					  yourself))
		equals: 'environment: A=1 B=x=y'
]

{ #category : 'tests' }
WasmComponentProgramTest >> testFolderThatDoesNotExist [

	self
		should: [
				self probe run: (WasmProgram new
						 readFolder: folder / 'none' as: '/data';
						 yourself) ]
		raise: WasmError
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testInput [

	self
		assert: (self print: #( 'input' ) with: (WasmProgram new
					  inputText: self wideText;
					  yourself))
		equals: 'input: ' , self wideText
]

{ #category : 'tests' }
WasmComponentProgramTest >> testInterfaceInPlaceOfWasi [
	"A program with the random numbers of Pharo gives the same each time. The order does not matter."

	| instance |
	instance := self randomComponent instantiateWith: [ :given |
			            given at: 'wasi:random/random' at: 'get-random-u64' do: [ 9 ].
			            given addProgram: WasmProgram new ].
	self assert: (instance at: 'run') value equals: 9.
	instance := self randomComponent instantiateWith: [ :given |
			            given addProgram: WasmProgram new.
			            given at: 'wasi:random/random' at: 'get-random-u64' do: [ 9 ] ].
	self assert: (instance at: 'run') value equals: 9
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testNetworkIsNeverGiven [
	"A program that gets all that a WasmProgram can give has no network. A server listens, so that a connection could be made."

	| server lines |
	server := Socket newTCP.
	lines := [
		         server listenOn: 0 backlogSize: 1 interface: #[ 127 0 0 1 ].
		         self
			         print: {
					         'sockets'.
					         ('connect 127.0.0.1:' , server localPort printString).
					         'listen 127.0.0.1:0'.
					         'send 127.0.0.1:9'.
					         'resolve localhost:80' }
			         with: ((self programOnFolder: #writeFolder:as:)
					          at: 'NAME' put: 'value';
					          yourself) ] ensure: [ server destroy ].
	lines := lines lines.
	self assert: lines first equals: 'sockets: access-denied access-denied'.
	self assert: lines size equals: 5.
	lines allButFirstDo: [ :line | self assert: (line includesSubstring: 'refused') ]
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testNothingIsGiven [
	"The clocks and the random numbers are not here: a program always has them."

	| output |
	output := self print: {
			          'environment'.
			          'input'.
			          'folders'.
			          'terminal'.
			          'read /file'.
			          'read file'.
			          ('read ' , (folder / 'file') fullName).
			          'list /'.
			          'write /new text'.
			          ('delete ' , (folder / 'file') fullName) }.
	self
		assert: output lines
		equals: #( 'environment: ' 'input: ' 'folders: ' 'terminal: false' 'read refused: NotFound' 'read refused: NotFound'
			   'read refused: NotFound' 'list refused: NotFound' 'write refused: NotFound' 'delete refused: NotFound' ).
	self assert: (folder / 'file') exists
]

{ #category : 'tests' }
WasmComponentProgramTest >> testOneProgramForEachStore [

	| store |
	store := WasmStore new.
	self probe run: WasmProgram new in: store.
	self should: [ self probe run: WasmProgram new in: store ] raise: WasmError
]

{ #category : 'tests' }
WasmComponentProgramTest >> testOutput [

	| run |
	run := self probe run: (WasmProgram new
			        arguments: #( 'error first' 'arguments' 'error second' );
			        yourself).
	self assert: run outputText lines equals: #( 'error: written' 'arguments: 4' 'error: written' ).
	self assert: run errorText lines equals: #( 'first' 'second' ).
	self assert: run isSuccess
]

{ #category : 'tests' }
WasmComponentProgramTest >> testOutputBeforeTheEnd [
	"A stream of the user gets what is printed while the program goes on."

	| output process |
	output := WriteStream on: ByteArray new.
	self probe.
	process := [
		           [
			           self probe run: (WasmProgram new
					            arguments: #( 'arguments' 'sleep 10000' );
					            output: output;
					            yourself) ]
			           on: WasmError
			           do: [ :error | error return ] ] fork.
	100 timesRepeat: [ output isEmpty ifTrue: [ 20 milliSeconds wait ] ].
	self assert: output contents utf8Decoded trimRight equals: 'arguments: 3'.
	process terminate
]

{ #category : 'tests - limits' }
WasmComponentProgramTest >> testOutputLimit [

	| program |
	program := WasmProgram new
		           outputLimit: 100 * 1024;
		           yourself.
	self assert: (self print: #( 'print 90' ) with: program) size > (90 * 1024).
	self should: [ self print: #( 'print 100000' ) with: program ] raise: WasmLimitError
]

{ #category : 'tests' }
WasmComponentProgramTest >> testOutputOnStreams [

	| output errorOutput |
	output := WriteStream on: ByteArray new.
	errorOutput := WriteStream on: ByteArray new.
	self probe run: (WasmProgram new
			 arguments: #( 'error text' );
			 output: output;
			 errorOutput: errorOutput;
			 yourself).
	self assert: output contents utf8Decoded trimRight equals: 'error: written'.
	self assert: errorOutput contents utf8Decoded trimRight equals: 'text'
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testOutsideOfFolder [
	"Neither with a path, nor with a link that the user made."

	| lines |
	OSPlatform current isWindows ifTrue: [ self skipFor: 'Windows makes no such link without more rights.' ].
	self
		assert: (LibC runCommand: ('ln -s "{1}" "{2}"' format: {
						  (folder / 'file') fullName.
						  (folder / 'given' / 'link') fullName }))
		equals: 0.
	lines := (self
		          print: {
				          'read /data/../file'.
				          'read /data/link'.
				          ('read ' , (folder / 'file') fullName).
				          'write /data/../file new'.
				          'write /data/link new'.
				          'rename /data/file /data/../moved'.
				          'delete /data/../file' }
		          with: (self programOnFolder: #writeFolder:as:)) lines.
	self assert: lines size equals: 7.
	lines do: [ :line | self assert: (line includesSubstring: 'refused') ].
	self assert: (folder / 'file') contents equals: 'outside'
]

{ #category : 'tests' }
WasmComponentProgramTest >> testProgramWithoutWasi [
	"The message says how to give WASI."

	self
		should: [ self probe instantiate ]
		raise: WasmLinkError
		whoseDescriptionIncludes: '#run:'
		description: 'The message says how to give WASI'
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testReadFolder [

	self
		assert: (self
				 print:
					 #( 'folders' 'list /data' 'read /data/file' 'write /data/file new' 'write /data/new text' 'delete /data/file'
					    'make /data/folder' 'rename /data/file /data/other' )
				 with: (self programOnFolder: #readFolder:as:)) lines
		equals: #( 'folders: /data ' 'list: file' 'read: inside' 'write refused: PermissionDenied' 'write refused: PermissionDenied'
			   'delete refused: PermissionDenied' 'make refused: PermissionDenied' 'rename refused: PermissionDenied' ).
	self assert: (folder / 'given' / 'file') contents equals: 'inside'.
	self assert: (folder / 'given') children size equals: 1
]

{ #category : 'tests - limits' }
WasmComponentProgramTest >> testSleep [
	"The other processes of Pharo go on."

	| text isOver |
	self probe.
	isOver := false.
	[
		10 milliSeconds wait.
		isOver := true ] fork.
	text := self print: #( 'sleep 100' ).
	self assert: isOver.
	self assert: ((text allButFirst: 'sleep: ' size) asInteger between: 100 and: 5000)
]

{ #category : 'tests' }
WasmComponentProgramTest >> testStatus [
	"Rust tells only whether all went well."

	| run |
	self
		assert: (self probe run: (WasmProgram new
					  arguments: #( 'exit 0' 'name' );
					  yourself)) status
		equals: 0.
	run := self probe run: (WasmProgram new
			        arguments: #( 'exit 7' 'name' );
			        yourself).
	self assert: run status equals: 1.
	self deny: run isSuccess.
	self assertEmpty: run output
]

{ #category : 'tests - limits' }
WasmComponentProgramTest >> testTerminate [
	"The end of a process ends the program that sleeps in it, and the store is free."

	| store process duration |
	self probe.
	store := WasmStore new.
	process := [
		           self probe
			           run: (WasmProgram new
					            arguments: #( 'sleep 60000' );
					            yourself)
			           in: store ] fork.
	50 milliSeconds wait.
	duration := [ process terminate ] timeToRun.
	self assert: process isTerminated.
	self assert: duration < 5 seconds.
	self should: [ self probe run: WasmProgram new in: store ] raise: WasmError
]

{ #category : 'tests - limits' }
WasmComponentProgramTest >> testTimeLimit [
	"It holds for a program that computes, that sleeps, that reads files, and that writes."

	self probe.
	#( 'turn' 'sleep 60000' 'read-often /data/file 100000000' 'print 100000000' ) do: [ :action |
			self
				assert: [
						self probe
							run: ((self programOnFolder: #readFolder:as:)
									 arguments: { action };
									 outputLimit: SmallInteger maxVal;
									 output: NullStream new;
									 yourself)
							in: (WasmStore new
									 timeLimit: 200 milliSeconds;
									 yourself) ]
				endsWith: WasmTimeLimitError
				within: 5 seconds ]
]

{ #category : 'tests' }
WasmComponentProgramTest >> testTrap [
	"What the program printed about it is in the streams of the user."

	| errorOutput |
	errorOutput := WriteStream on: ByteArray new.
	self
		should: [
				self probe run: (WasmProgram new
						 arguments: #( 'panic help' );
						 errorOutput: errorOutput;
						 yourself) ]
		raise: WasmTrap.
	self assert: (errorOutput contents utf8Decoded includesSubstring: 'help')
]

{ #category : 'tests' }
WasmComponentProgramTest >> testWasiForALibrary [

	| function |
	self should: [ self randomComponent instantiate ] raise: WasmLinkError.
	function := (self randomComponent instantiateWith: [ :given | given addProgram: WasmProgram new ]) at: 'run'.
	self deny: function value equals: function value
]

{ #category : 'tests - sandbox' }
WasmComponentProgramTest >> testWriteFolder [

	self
		assert: (self
				 print: #( 'write /data/new text' 'read /data/new' 'make /data/folder' 'rename /data/new /data/folder/moved'
					    'delete /data/file' 'list /data' )
				 with: (self programOnFolder: #writeFolder:as:)) lines
		equals: #( 'write: written' 'read: text' 'make: made' 'rename: renamed' 'delete: deleted' 'list: folder' ).
	self assert: (folder / 'given' / 'folder' / 'moved') contents equals: 'text'.
	self deny: (folder / 'given' / 'file') exists
]
