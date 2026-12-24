"
I am the run of a program that is a module, for the version of WASI named wasi_snapshot_preview1.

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
	run status ""3""

Instance variables:
- systems: the instance of the small module of WasmSystemFunction, for each memory
"
Class {
	#name : 'WasmModuleRun',
	#superclass : 'WasmProgramRun',
	#instVars : [
		'systems'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'functions' }
WasmModuleRun >> call: aName with: someArguments in: memory [
	"Call a function of WASI as if the program called it."

	^ ((self systemFor: memory) at: aName) valueWithArguments: someArguments
]

{ #category : 'functions' }
WasmModuleRun >> defineIn: someImports [

	WasmSystemFunction parameters keysDo: [ :name |
		name = 'fd_write' ifFalse: [ someImports ofSystemAt: name put: (WasmSystemFunction named: name for: self) ] ].
	self defineOwnIn: someImports
]

{ #category : 'functions' }
WasmModuleRun >> defineOwnIn: someImports [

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

{ #category : 'initialization' }
WasmModuleRun >> initialize [

	super initialize.
	systems := Dictionary new
]

{ #category : 'private' }
WasmModuleRun >> invalidArgument [
	"The number of the error __WASI_ERRNO_INVAL."

	^ 28
]

{ #category : 'private' }
WasmModuleRun >> maximumCount [
	"How many parts or subscriptions one call can have. Systems have such a limit as well, often the same."

	^ 1024
]

{ #category : 'functions' }
WasmModuleRun >> nowOn: aClock from: memory [
	"What the clock of WASI shows, in nanoseconds."

	^ self call: 'now' with: { aClock } in: memory
]

{ #category : 'private' }
WasmModuleRun >> outputFor: aFile [

	^ aFile = 1
		  ifTrue: [ output ]
		  ifFalse: [ errorOutput ]
]

{ #category : 'private' }
WasmModuleRun >> systemFor: memory [
	"The instance of WasmSystemFunction class>>#moduleText for this memory. A program that uses no file does not need it."

	^ systems at: memory ifAbsentPut: [
			  store engine systemModule instantiateIn: store with: [ :given |
					  given
						  addSystem;
						  at: 'program' at: 'memory' put: memory ] ]
]

{ #category : 'private' }
WasmModuleRun >> unsigned: anInteger [
	"An address or a size of the program, which WebAssembly gives as an i32."

	^ anInteger bitAnd: 16rFFFFFFFF
]

{ #category : 'functions' }
WasmModuleRun >> waitFor: count subscriptionsAt: anOffset of: memory eventsAt: anEventOffset readyAt: aReadyOffset [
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
WasmModuleRun >> write: count partsAt: aTable of: memory on: aFile sizeAt: aSizeOffset [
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
