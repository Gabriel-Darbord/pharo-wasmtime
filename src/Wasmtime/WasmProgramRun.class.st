"
I am one run of a WASI program: what it wrote, and how it ended.

Wasmtime does the files, the clocks and the random numbers: see WasmSystemFunction. Three functions are mine:
- fd_write, for the two outputs. Wasmtime would call Pharo from another thread, which the VM does not survive.
- poll_oneoff, with which a program sleeps. The other processes of Pharo go on, and the time limit holds.
- proc_exit, with which a program ends itself. Wasmtime takes only a status below 126.

What fd_write writes to other files goes back to Wasmtime.

Example:

	| run |
	run := (WasmModule fromText: '(module
		(import ""wasi_snapshot_preview1"" ""proc_exit"" (func $exit (param i32)))
		(memory (export ""memory"") 0)
		(func (export ""_start"") (call $exit (i32.const 3))))') run: WasmProgram new.
	run status. ""3""
	run isSuccess ""false""

Instance variables:
- program: the WasmProgram, which says what the program gets
- store: the WasmStore where it runs
- output: the binary stream of the standard output
- errorOutput: the binary stream of the standard error output
- writtenSize: how many bytes the program wrote on both
- systems: the instance of the small module of WasmSystemFunction, for each memory
- status: the number that the program ended with, or nil while it runs
"
Class {
	#name : 'WasmProgramRun',
	#superclass : 'Object',
	#instVars : [
		'program',
		'store',
		'output',
		'errorOutput',
		'writtenSize',
		'systems',
		'status'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'instance creation' }
WasmProgramRun class >> of: aProgram in: aStore [

	^ self new
		  program: aProgram store: aStore;
		  yourself
]

{ #category : 'functions' }
WasmProgramRun >> call: aName with: someArguments in: memory [
	"Call a function of WASI as if the program called it."

	^ ((self systemFor: memory) at: aName) valueWithArguments: someArguments
]

{ #category : 'functions' }
WasmProgramRun >> defineIn: someImports [

	WasmSystemFunction parameters keysDo: [ :name |
		name = 'fd_write' ifFalse: [ someImports ofSystemAt: name put: (WasmSystemFunction named: name for: self) ] ].
	self defineOwnIn: someImports
]

{ #category : 'functions' }
WasmProgramRun >> defineOwnIn: someImports [

	someImports
		ofSystemAt: 'fd_write' put: (WasmMemoryHostFunction
				 block: [ :memory :file :table :count :sizeOffset |
						 self
							 write: (self unsigned: count)
							 partsAt: (self unsigned: table)
							 of: memory
							 on: file
							 sizeAt: (self unsigned: sizeOffset) ]
				 type: (WasmSystemFunction typeOf: 'fd_write'));
		ofSystemAt: 'poll_oneoff' put: (WasmMemoryHostFunction
				 block: [ :memory :subscriptions :events :count :readyOffset |
						 self
							 waitFor: (self unsigned: count)
							 subscriptionsAt: (self unsigned: subscriptions)
							 of: memory
							 eventsAt: (self unsigned: events)
							 readyAt: (self unsigned: readyOffset) ]
				 type: (WasmFunctionType from: #( i32 i32 i32 i32 ) to: #( i32 )));
		ofSystemAt: 'proc_exit' put: (WasmHostFunction
				 block: [ :number | (WasmExit new status: (self unsigned: number)) signal ]
				 type: (WasmFunctionType from: #( i32 ) to: #(  )))
]

{ #category : 'accessing' }
WasmProgramRun >> errorOutput [
	"The bytes that the program wrote on its standard error output, unless the WasmProgram named a stream for them."

	^ errorOutput contents
]

{ #category : 'accessing' }
WasmProgramRun >> errorText [

	^ WasmText from: self errorOutput
]

{ #category : 'initialization' }
WasmProgramRun >> initialize [

	super initialize.
	writtenSize := 0.
	systems := Dictionary new
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionErrors: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Errors'>
	^ self paneOf: self errorOutput on: aBuilder
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionErrorsContext: aContext [

	aContext active: (program errorOutput isNil and: [ errorOutput contents isNotEmpty ])
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionOutput: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Output'>
	^ self paneOf: self output on: aBuilder
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionOutputContext: aContext [
	"A stream that the WasmProgram named can be a file or a socket: I do not read it."

	aContext active: program output isNil
]

{ #category : 'private' }
WasmProgramRun >> invalidArgument [
	"The number of the error __WASI_ERRNO_INVAL."

	^ 28
]

{ #category : 'testing' }
WasmProgramRun >> isSuccess [

	^ status = 0
]

{ #category : 'private' }
WasmProgramRun >> maximumCount [
	"How many parts or subscriptions one call can have. Systems have such a limit as well, often the same."

	^ 1024
]

{ #category : 'functions' }
WasmProgramRun >> nowOn: aClock from: memory [
	"What the clock of WASI shows, in nanoseconds."

	^ self call: 'now' with: { aClock } in: memory
]

{ #category : 'accessing' }
WasmProgramRun >> output [
	"The bytes that the program wrote on its standard output, unless the WasmProgram named a stream for them."

	^ output contents
]

{ #category : 'private' }
WasmProgramRun >> outputFor: aFile [

	^ aFile = 1
		  ifTrue: [ output ]
		  ifFalse: [ errorOutput ]
]

{ #category : 'accessing' }
WasmProgramRun >> outputText [

	^ WasmText from: self output
]

{ #category : 'inspecting' }
WasmProgramRun >> paneOf: someBytes on: aBuilder [
	"The bytes as text, or as they are when they are no text."

	| text |
	text := [ WasmText from: someBytes ]
		        on: ZnCharacterEncodingError
		        do: [ :error | someBytes printString ].
	^ aBuilder newText
		  text: text;
		  beNotEditable;
		  yourself
]

{ #category : 'printing' }
WasmProgramRun >> printOn: aStream [

	super printOn: aStream.
	aStream << '(status: '.
	aStream print: status.
	aStream << ', '.
	aStream print: writtenSize.
	aStream << ' bytes written)'
]

{ #category : 'accessing' }
WasmProgramRun >> program [

	^ program
]

{ #category : 'initialization' }
WasmProgramRun >> program: aProgram store: aStore [

	program := aProgram.
	store := aStore.
	output := program output ifNil: [ WriteStream on: ByteArray new ].
	errorOutput := program errorOutput ifNil: [ WriteStream on: ByteArray new ].
	store checkHasNoProgram.
	store beginProgram: self with: (program newNativeFor: store library)
]

{ #category : 'private' }
WasmProgramRun >> reserve: aSize [
	"Count what is written, before it is copied."

	writtenSize + aSize > program outputLimit ifTrue: [
		WasmLimitError signal: ('The program writes more than its limit of {1} bytes.' format: { program outputLimit }) ].
	writtenSize := writtenSize + aSize
]

{ #category : 'running' }
WasmProgramRun >> runDuring: aBlock [
	"A program ends when its function _start returns, or when it says so with a status."

	status := [
		          aBlock value.
		          0 ]
		          on: WasmExit
		          do: [ :exit | exit status ]
]

{ #category : 'accessing' }
WasmProgramRun >> status [
	"0 when all went well."

	^ status
]

{ #category : 'accessing' }
WasmProgramRun >> store [

	^ store
]

{ #category : 'private' }
WasmProgramRun >> systemFor: memory [
	"The instance of WasmSystemFunction class>>#moduleText for this memory. A program that uses no file does not need it."

	^ systems at: memory ifAbsentPut: [
			  store engine systemModule instantiateIn: store with: [ :given |
					  given
						  addSystem;
						  at: 'program' at: 'memory' put: memory ] ]
]

{ #category : 'private' }
WasmProgramRun >> unsigned: anInteger [
	"An address or a size of the program, which WebAssembly gives as an i32."

	^ anInteger bitAnd: 16rFFFFFFFF
]

{ #category : 'functions' }
WasmProgramRun >> waitFor: count subscriptionsAt: anOffset of: memory eventsAt: anEventOffset readyAt: aReadyOffset [
	"The function poll_oneoff of WASI. Wait until one of the subscriptions is over, write an event for each that is, and then how many there are."

	| subscriptions ready |
	(count between: 1 and: self maximumCount) ifFalse: [ ^ self invalidArgument ].
	subscriptions := (0 to: count - 1) collect: [ :index |
			                 WasmSubscription new
				                 readFrom: (memory bytesAt: index * 48 + anOffset size: 48);
				                 yourself ].
	(subscriptions allSatisfy: [ :each | each isValid ]) ifFalse: [ ^ self invalidArgument ].
	subscriptions do: [ :each | each startWith: [ :clock | self nowOn: clock from: memory ] ].
	store waitUntil: (subscriptions collect: [ :each | each end ]) min.
	ready := subscriptions select: [ :each | each isOver ].
	ready withIndexDo: [ :each :index | memory bytesAt: (index - 1) * 32 + anEventOffset put: each event ].
	memory uint32AtOffset: aReadyOffset put: ready size.
	^ 0
]

{ #category : 'functions' }
WasmProgramRun >> write: count partsAt: aTable of: memory on: aFile sizeAt: aSizeOffset [
	"The function fd_write of WASI. The table has the address and the size of each part. The files 1 and 2 are the outputs."

	| parts stream size |
	(aFile between: 1 and: 2) ifFalse: [
			^ self
				  call: 'fd_write'
				  with: {
						  aFile.
						  aTable.
						  count.
						  aSizeOffset }
				  in: memory ].
	count > self maximumCount ifTrue: [ ^ self invalidArgument ].
	parts := memory bytesAt: aTable size: count * 8.
	size := (0 to: count - 1) inject: 0 into: [ :sum :index | sum + (parts uint32AtOffset: index * 8 + 4) ].
	self reserve: size.
	stream := self outputFor: aFile.
	0 to: count - 1 do: [ :index |
	stream nextPutAll: (memory bytesAt: (parts uint32AtOffset: index * 8) size: (parts uint32AtOffset: index * 8 + 4)) ].
	memory uint32AtOffset: aSizeOffset put: size.
	^ 0
]
