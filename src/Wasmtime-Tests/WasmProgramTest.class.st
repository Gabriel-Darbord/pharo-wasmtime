"
I test WASI programs. Their text is short: #moduleFrom: puts the imports, a memory and two functions around the body of _start.

- $print writes some bytes of the memory on a file.
- $end ends the program with a status.

Example:

	WasmProgramTest run: #testOutput
"
Class {
	#name : 'WasmProgramTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'folder'
	],
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'asserting' }
WasmProgramTest >> assertTimeLimitOf: aProgram calling: aName with: parametersText with: argumentsText [
	"A program that only asks the system uses little fuel. The time limit holds, and the other processes go on."

	| module store ticks isOver duration |
	self needLibrary.
	module := WasmModule fromText: ('(module
		(import "wasi_snapshot_preview1" "{1}" (func $ask (param {2}) (result i32)))
		(memory (export "memory") 10)
		(func (export "_start") (loop (drop (call $ask {3})) (br 0))))' format: {
				           aName.
				           parametersText.
				           argumentsText }).
	store := WasmStore new
		         timeLimit: 200 milliSeconds;
		         yourself.
	ticks := 0.
	isOver := false.
	[
		[ isOver ] whileFalse: [
				5 milliSeconds wait.
				ticks := ticks + 1 ] ] forkAt: Processor activePriority + 1.
	duration := [ self should: [ module run: aProgram in: store ] raise: WasmTimeLimitError ] timeToRun.
	isOver := true.
	self assert: duration < 2 seconds.
	self assert: ticks > 5
]

{ #category : 'support' }
WasmProgramTest >> moduleFrom: aBody [
	"The addresses 0 to 63 are for what the functions of WASI answer. The path 'file' is at 64, '../file' at 72 and 'new' at 80."

	self needLibrary.
	^ WasmModule fromText: '(module
	(import "wasi_snapshot_preview1" "fd_write" (func $write (param i32 i32 i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "fd_read" (func $read (param i32 i32 i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "path_open" (func $open (param i32 i32 i32 i32 i32 i64 i64 i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "args_sizes_get" (func $argument_sizes (param i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "args_get" (func $arguments (param i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "environ_sizes_get" (func $variable_sizes (param i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "environ_get" (func $variables (param i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "random_get" (func $random (param i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "clock_time_get" (func $clock (param i32 i64 i32) (result i32)))
	(import "wasi_snapshot_preview1" "poll_oneoff" (func $poll (param i32 i32 i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "proc_exit" (func $end (param i32)))
	(memory (export "memory") 1)
	(data (i32.const 64) "file")
	(data (i32.const 72) "../file")
	(data (i32.const 80) "new")
	(func $print (param $file i32) (param $offset i32) (param $size i32) (result i32)
		(i32.store (i32.const 0) (local.get $offset))
		(i32.store (i32.const 4) (local.get $size))
		(call $write (local.get $file) (i32.const 0) (i32.const 1) (i32.const 8)))
	(func (export "_start") ' , aBody , '))'
]

{ #category : 'support' }
WasmProgramTest >> openAt: aPathOffset size: aSize flags: someFlags rights: someRights [
	"The instructions that open a file of the first folder that was given. Its number is then at 16. When it fails, the program ends with the number of the error."

	^ '(i32.store (i32.const 20) (call $open (i32.const 3) (i32.const 0) (i32.const {1}) (i32.const {2}) (i32.const {3}) (i64.const {4}) (i64.const 0) (i32.const 0) (i32.const 16)))
		(if (i32.load (i32.const 20)) (then (call $end (i32.load (i32.const 20)))))' format: {
			  aPathOffset.
			  aSize.
			  someFlags.
			  someRights }
]

{ #category : 'support' }
WasmProgramTest >> readToOutput [
	"The instructions that copy up to 100 bytes of the file at 16 to the output."

	^ '(i32.store (i32.const 24) (i32.const 1000))
		(i32.store (i32.const 28) (i32.const 100))
		(drop (call $read (i32.load (i32.const 16)) (i32.const 24) (i32.const 1) (i32.const 32)))
		(drop (call $print (i32.const 1) (i32.const 1000) (i32.load (i32.const 32))))'
]

{ #category : 'running' }
WasmProgramTest >> setUp [

	super setUp.
	folder := FileLocator temp asFileReference / ('wasmtime-program-' , UUID new asString36).
	folder ensureCreateDirectory.
	(folder / 'given') ensureCreateDirectory.
	folder / 'file' writeStreamDo: [ :stream | stream nextPutAll: 'outside' ].
	folder / 'given' / 'file' writeStreamDo: [ :stream | stream nextPutAll: 'inside' ]
]

{ #category : 'running' }
WasmProgramTest >> tearDown [

	folder ifNotNil: [ folder ensureDeleteAll ].
	super tearDown
]

{ #category : 'tests' }
WasmProgramTest >> testArguments [

	| module |
	module := self moduleFrom: '
		(drop (call $argument_sizes (i32.const 16) (i32.const 20)))
		(drop (call $arguments (i32.const 1000) (i32.const 2000)))
		(drop (call $print (i32.const 1) (i32.const 2000) (i32.load (i32.const 20))))
		(call $end (i32.load (i32.const 16)))'.
	self assert: (self textsIn: (module run: WasmProgram new) output) equals: #( 'program' ).
	self assert: (module run: WasmProgram new) status equals: 1.
	self
		assert: (self textsIn: (module run: (WasmProgram new
						   name: 'tool';
						   arguments: {
								   self wideText.
								   '' };
						   yourself)) output)
		equals: {
				'tool'.
				self wideText.
				'' }
]

{ #category : 'tests' }
WasmProgramTest >> testEnvironment [

	| module |
	module := self moduleFrom: '
		(drop (call $variable_sizes (i32.const 16) (i32.const 20)))
		(drop (call $variables (i32.const 1000) (i32.const 2000)))
		(drop (call $print (i32.const 1) (i32.const 2000) (i32.load (i32.const 20))))'.
	self assertEmpty: (module run: WasmProgram new) output.
	self
		assert: (self textsIn: (module run: (WasmProgram new
						   at: 'A' put: '1';
						   at: 'B' put: 'x=y';
						   yourself)) output)
		equals: #( 'A=1' 'B=x=y' )
]

{ #category : 'tests' }
WasmProgramTest >> testFolderThatDoesNotExist [

	self
		should: [
				(self moduleFrom: '') run: (WasmProgram new
						 readFolder: folder / 'none' as: '/data';
						 yourself) ]
		raise: WasmError
]

{ #category : 'tests' }
WasmProgramTest >> testFolderThatWasNotGiven [
	"8 is the number of the error for a file that is not open."

	self
		assert: ((self moduleFrom: (self
					   openAt: 64
					   size: 4
					   flags: 0
					   rights: 2)) run: WasmProgram new) status
		equals: 8
]

{ #category : 'tests' }
WasmProgramTest >> testFunctionGivenBeforeWasi [

	| instance |
	instance := (self moduleFrom: '(drop (call $random (i32.const 1000) (i32.const 3)))') instantiateWith: [ :given |
			            given at: 'wasi_snapshot_preview1' at: 'random_get' withMemoryDo: [ :memory :offset :size |
					            memory bytesAt: offset put: (ByteArray new: size withAll: 9).
					            0 ].
			            given addProgram: WasmProgram new ].
	(instance at: '_start') value.
	self assert: ((instance at: 'memory') bytesAt: 1000 size: 3) equals: #[ 9 9 9 ]
]

{ #category : 'tests' }
WasmProgramTest >> testFunctionInPlaceOfWasi [
	"A program with the random numbers of Pharo gives the same each time."

	| instance run |
	instance := (self moduleFrom:
		             '(drop (call $random (i32.const 1000) (i32.const 3))) (drop (call $print (i32.const 1) (i32.const 1000) (i32.const 3)))')
		            instantiateWith: [ :given |
				            run := given addProgram: WasmProgram new.
				            given at: 'wasi_snapshot_preview1' at: 'random_get' withMemoryDo: [ :memory :offset :size |
						            memory bytesAt: offset put: (ByteArray new: size withAll: 9).
						            0 ] ].
	(instance at: '_start') value.
	self assert: run output equals: #[ 9 9 9 ]
]

{ #category : 'tests' }
WasmProgramTest >> testInput [

	| module |
	module := self moduleFrom: '(i32.store (i32.const 16) (i32.const 0)) ' , self readToOutput.
	self assertEmpty: (module run: WasmProgram new) output.
	self
		assert: (module run: (WasmProgram new
					  inputText: self wideText;
					  yourself)) outputText
		equals: self wideText
]

{ #category : 'tests' }
WasmProgramTest >> testLargestStatus [
	"Wasmtime takes no status above 125, and signals an error of its own."

	#( -1 4294967295 200 200 ) pairsDo: [ :number :status |
			| module |
			module := self moduleFrom: ('(call $end (i32.const {1}))' format: { number }).
			self assert: (module run: WasmProgram new) status equals: status ]
]

{ #category : 'tests' }
WasmProgramTest >> testModuleThatIsNoProgram [

	self needLibrary.
	self should: [ (WasmModule fromText: '(module)') run: WasmProgram new ] raise: WasmArgumentError
]

{ #category : 'tests' }
WasmProgramTest >> testOneProgramForEachStore [

	| store module |
	module := self moduleFrom: ''.
	store := WasmStore new.
	module run: WasmProgram new in: store.
	self should: [ module run: WasmProgram new in: store ] raise: WasmError
]

{ #category : 'tests' }
WasmProgramTest >> testOutput [

	| run |
	run := (self moduleFrom: '
		(drop (call $print (i32.const 1) (i32.const 64) (i32.const 4)))
		(drop (call $print (i32.const 2) (i32.const 80) (i32.const 3)))
		(drop (call $print (i32.const 1) (i32.const 80) (i32.const 3)))') run: WasmProgram new.
	self assert: run outputText equals: 'filenew'.
	self assert: run errorText equals: 'new'.
	self assert: run isSuccess
]

{ #category : 'tests' }
WasmProgramTest >> testOutputLimit [
	"The size is looked at before the bytes are copied."

	| program module |
	program := WasmProgram new
		           outputLimit: 1000;
		           yourself.
	module := self moduleFrom: '(loop (drop (call $print (i32.const 1) (i32.const 64) (i32.const 4))) (br 0))'.
	self should: [ module run: program ] raise: WasmLimitError.
	module := self moduleFrom: '(drop (call $print (i32.const 1) (i32.const 0) (i32.const 1001)))'.
	self should: [ module run: program ] raise: WasmLimitError.
	module := self moduleFrom: '(drop (call $print (i32.const 1) (i32.const 0) (i32.const 1000)))'.
	self assert: (module run: program) output size equals: 1000
]

{ #category : 'tests' }
WasmProgramTest >> testOutputOnStreams [

	| output errorOutput |
	output := WriteStream on: ByteArray new.
	errorOutput := WriteStream on: ByteArray new.
	(self moduleFrom: '
		(drop (call $print (i32.const 1) (i32.const 64) (i32.const 4)))
		(drop (call $print (i32.const 2) (i32.const 80) (i32.const 3)))') run: (WasmProgram new
			 output: output;
			 errorOutput: errorOutput;
			 yourself).
	self assert: output contents equals: 'file' asByteArray.
	self assert: errorOutput contents equals: 'new' asByteArray
]

{ #category : 'tests' }
WasmProgramTest >> testOutputOutsideOfMemory [

	self
		should: [ (self moduleFrom: '(drop (call $print (i32.const 1) (i32.const -16) (i32.const 100)))') run: WasmProgram new ]
		raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
WasmProgramTest >> testProgramWithoutWasi [
	"The message says how to give WASI."

	[
		(self moduleFrom: '') instantiate.
		self fail: 'The module got WASI unasked.' ]
		on: WasmLinkError
		do: [ :error | self assert: (error messageText includesSubstring: '#run:') ]
]

{ #category : 'tests' }
WasmProgramTest >> testRandom [

	| module |
	module := self moduleFrom:
		          '(drop (call $random (i32.const 1000) (i32.const 32))) (drop (call $print (i32.const 1) (i32.const 1000) (i32.const 32)))'.
	self deny: (module run: WasmProgram new) output equals: (module run: WasmProgram new) output
]

{ #category : 'tests' }
WasmProgramTest >> testReadFolder [

	| program |
	program := WasmProgram new
		           readFolder: folder / 'given' as: '/data';
		           yourself.
	self
		assert: ((self moduleFrom: (self
					   openAt: 64
					   size: 4
					   flags: 0
					   rights: 2) , self readToOutput) run: program) outputText
		equals: 'inside'
]

{ #category : 'tests' }
WasmProgramTest >> testReadFolderCannotBeChanged [

	| program |
	program := WasmProgram new
		           readFolder: folder / 'given' as: '/data';
		           yourself.
	self deny: ((self moduleFrom: (self
				   openAt: 80
				   size: 3
				   flags: 1
				   rights: 64)) run: program) isSuccess.
	self deny: (folder / 'given' / 'new') exists.
	self deny: ((self moduleFrom: (self
				   openAt: 64
				   size: 4
				   flags: 0
				   rights: 64)) run: program) isSuccess
]

{ #category : 'tests' }
WasmProgramTest >> testReadFolderCannotBeLeft [
	"63 is the number of the error for what is not allowed."

	| program |
	program := WasmProgram new
		           readFolder: folder / 'given' as: '/data';
		           yourself.
	self
		assert: ((self moduleFrom: (self
					   openAt: 72
					   size: 7
					   flags: 0
					   rights: 2)) run: program) status
		equals: 63
]

{ #category : 'tests' }
WasmProgramTest >> testSleep [
	"The other processes of Pharo go on."

	| module run isOver duration |
	module := self moduleFrom: (self waitInstructions: 100000000 flags: 0).
	isOver := false.
	[
		(Delay forMilliseconds: 10) wait.
		isOver := true ] fork.
	duration := [ run := module run: WasmProgram new ] timeToRun.
	self assert: run status equals: 0.
	self assert: isOver.
	"The two clocks differ by some milliseconds."
	self assert: duration >= 90 milliSeconds.
	self assert: duration < 5 seconds
]

{ #category : 'tests' }
WasmProgramTest >> testSleepEndsWithTheTimeLimit [

	| store duration module |
	module := self moduleFrom: (self waitInstructions: 60000000000 flags: 0).
	store := WasmStore new
		         timeLimit: 100 milliSeconds;
		         yourself.
	duration := [ self should: [ module run: WasmProgram new in: store ] raise: WasmTimeLimitError ] timeToRun.
	self assert: duration < 5 seconds
]

{ #category : 'tests' }
WasmProgramTest >> testSleepUntil [

	| duration module |
	module := self moduleFrom:
		          '(drop (call $clock (i32.const 1) (i64.const 1) (i32.const 200)))' , (self waitInstructions: 100000000 flags: 1).
	duration := [ self assert: (module run: WasmProgram new) status equals: 0 ] timeToRun.
	self assert: duration >= 90 milliSeconds.
	self assert: duration < 5 seconds
]

{ #category : 'tests' }
WasmProgramTest >> testStatus [

	| run |
	run := (self moduleFrom: '(call $end (i32.const 3))') run: WasmProgram new.
	self assert: run status equals: 3.
	self deny: run isSuccess
]

{ #category : 'tests' }
WasmProgramTest >> testStatusOutsideOfRun [

	| instance |
	instance := (self moduleFrom: '(call $end (i32.const 3))') instantiateWith: [ :given | given addProgram: WasmProgram new ].
	[
		(instance at: '_start') value.
		self fail: 'The program did not end itself.' ]
		on: WasmExit
		do: [ :exit |
				self assert: exit status equals: 3.
				self deny: exit isSuccess ]
]

{ #category : 'tests' }
WasmProgramTest >> testTextThatCannotBeGiven [
	"C would cut the first one at its zero."

	| program text |
	program := WasmProgram new.
	text := Character null asString.
	self should: [ program arguments: { text } ] raise: WasmArgumentError.
	self should: [ program at: 'a' put: text ] raise: WasmArgumentError.
	self should: [ program readFolder: folder as: text ] raise: WasmArgumentError.
	self should: [ program at: 'a=b' put: 'c' ] raise: WasmArgumentError.
	self should: [ program at: '' put: 'c' ] raise: WasmArgumentError
]

{ #category : 'tests' }
WasmProgramTest >> testTimeLimitWithFiles [

	1 to: 200 do: [ :index | (folder / 'given' / ('file' , index asString)) ensureCreateFile ].
	self
		assertTimeLimitOf: (WasmProgram new
				 readFolder: folder / 'given' as: '/data';
				 yourself)
		calling: 'fd_readdir'
		with: 'i32 i32 i32 i64 i32'
		with: '(i32.const 3) (i32.const 1000) (i32.const 1000) (i64.const 0) (i32.const 8)'
]

{ #category : 'tests' }
WasmProgramTest >> testTimeLimitWithManyArguments [
	"Wasmtime counts them each time."

	self
		assertTimeLimitOf: (WasmProgram new
				 arguments: ((1 to: 20000) collect: [ :index | index asString ]);
				 yourself)
		calling: 'args_sizes_get'
		with: 'i32 i32'
		with: '(i32.const 0) (i32.const 8)'
]

{ #category : 'tests' }
WasmProgramTest >> testTimeLimitWithManyVariables [

	| program |
	program := WasmProgram new.
	1 to: 5000 do: [ :index | program at: 'V' , index asString put: '1' ].
	self
		assertTimeLimitOf: program
		calling: 'environ_sizes_get'
		with: 'i32 i32'
		with: '(i32.const 0) (i32.const 8)'
]

{ #category : 'tests' }
WasmProgramTest >> testTrap [

	self should: [ (self moduleFrom: 'unreachable') run: WasmProgram new ] raise: WasmTrap
]

{ #category : 'tests' }
WasmProgramTest >> testUnknownFunction [

	self needLibrary.
	self
		should: [
		(WasmModule fromText: '(module (import "wasi_snapshot_preview1" "none" (func)) (func (export "_start")))') run: WasmProgram new ]
		raise: WasmLinkError
]

{ #category : 'tests' }
WasmProgramTest >> testWriteFolder [
	"The function fd_write of Pharo gives this back to Wasmtime."

	| program run |
	program := WasmProgram new
		           writeFolder: folder / 'given' as: '/data';
		           yourself.
	run := (self moduleFrom: (self
			         openAt: 80
			         size: 3
			         flags: 1
			         rights: 64) , '
		(call $end (call $print (i32.load (i32.const 16)) (i32.const 64) (i32.const 4)))') run: program.
	self assert: run status equals: 0.
	self assertEmpty: run output.
	self assert: (folder / 'given' / 'new') contents equals: 'file'
]

{ #category : 'tests' }
WasmProgramTest >> testWrongType [
	"A module can ask for a function of WASI with a type of its own. It is refused before anything runs: Pharo would read more arguments than C gives."

	self needLibrary.
	#( '"fd_close" (func)' '"fd_close" (func (param i32))' '"path_open" (func (param i32) (result i32))'
	   '"fd_close" (func (param i64) (result i32))' '"clock_time_get" (func (param i32) (result i32))'
	   '"fd_write" (func (param i64 i64 i64 i64) (result i64))' '"poll_oneoff" (func (param i32 i32 i32 i32))'
	   '"proc_exit" (func (param f32))' '"fd_read" (memory 1)' ) do: [ :each |
			self
				should: [
						(WasmModule fromText:
							 ('(module (import "wasi_snapshot_preview1" {1}) (memory (export "memory") 1) (func (export "_start")))' format: { each }))
							run: WasmProgram new ]
				raise: WasmLinkError ]
]

{ #category : 'support' }
WasmProgramTest >> textsIn: aByteArray [
	"What C has as several texts, each with a zero at its end."

	^ (aByteArray splitOn: 0) allButLast collect: [ :each | each utf8Decoded ] as: Array
]

{ #category : 'support' }
WasmProgramTest >> waitInstructions: aNumber flags: someFlags [
	"Sleep for some nanoseconds, or until that time of the clock 1, which is at 200."

	^ '(i32.store8 (i32.const 108) (i32.const 0))
		(i32.store (i32.const 116) (i32.const 1))
		(i64.store (i32.const 124) (i64.add (i64.const {1}) (i64.load (i32.const 200))))
		(i32.store16 (i32.const 140) (i32.const {2}))
		(i64.store (i32.const 100) (i64.const 77))
		(call $poll (i32.const 100) (i32.const 300) (i32.const 1) (i32.const 40))
		call $end' format: {
			  aNumber.
			  someFlags }
]

{ #category : 'support' }
WasmProgramTest >> wideText [
	"A text that takes more bytes than it has characters."

	^ 'd' , (Character value: 233) asString , 'j' , (Character value: 224) asString
]
