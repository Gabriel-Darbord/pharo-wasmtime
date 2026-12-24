"
I am one run of a WASI program: what it wrote, and how it ended.

Wasmtime does most of WASI. Three functions are mine, because the image would stop with the program, or could not limit it:
- fd_write, for the two outputs. Wasmtime would call Pharo from another thread, which the VM does not survive.
- poll_oneoff, with which a program sleeps. The other processes of Pharo go on, and the time limit holds.
- random_get, which can fill the whole memory. The time limit is looked at after each call.

What is not for the outputs goes back to Wasmtime. It needs a module that exports the memory of the program, and that is the small module of #systemText.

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
- systems: the instance of the small module, for each memory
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

{ #category : 'accessing' }
WasmProgramRun class >> systemText [
	"The functions of WASI read and write the memory that their caller exports. Pharo exports none, so it calls them through this module, which gets the memory of the program and exports it again.
	The function now needs 8 bytes for the answer. It takes the first ones, and puts back what was there."

	^ '(module
	(import "wasi_snapshot_preview1" "fd_write" (func $write (param i32 i32 i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "random_get" (func $random (param i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "clock_time_get" (func $clock (param i32 i64 i32) (result i32)))
	(import "program" "memory" (memory 0))
	(export "memory" (memory 0))
	(func (export "write") (param i32 i32 i32 i32) (result i32)
		(call $write (local.get 0) (local.get 1) (local.get 2) (local.get 3)))
	(func (export "random") (param i32 i32) (result i32)
		(call $random (local.get 0) (local.get 1)))
	(func (export "now") (param i32) (result i64) (local $kept i64)
		(local.set $kept (i64.load (i32.const 0)))
		(drop (call $clock (local.get 0) (i64.const 1) (i32.const 0)))
		(i64.load (i32.const 0))
		(i64.store (i32.const 0) (local.get $kept))))'
]

{ #category : 'functions' }
WasmProgramRun >> defineIn: someImports [

	| system |
	system := someImports systemName.
	someImports at: system at: 'fd_write' withMemoryDo: [ :memory :file :table :count :sizeOffset |
			self
				write: (self unsigned: count)
				partsAt: (self unsigned: table)
				of: memory
				on: file
				sizeAt: (self unsigned: sizeOffset) ].
	someImports at: system at: 'poll_oneoff' withMemoryDo: [ :memory :subscriptions :events :count :readyOffset |
			self
				waitFor: (self unsigned: count)
				subscriptionsAt: (self unsigned: subscriptions)
				of: memory
				eventsAt: (self unsigned: events)
				readyAt: (self unsigned: readyOffset) ].
	someImports
		at: system
		at: 'random_get'
		withMemoryDo: [ :memory :offset :size | ((self systemFor: memory) at: 'random') value: offset value: size ]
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

	^ ((self systemFor: memory) at: 'now') value: aClock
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
	"The instance of #systemText for this memory. Most programs never need it."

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
			^ ((self systemFor: memory) at: 'write')
				  value: aFile
				  value: aTable
				  value: count
				  value: aSizeOffset ].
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
