"
I let one process in at a time, like a Mutex. The process that is in can come in again.

A Mutex can stay locked for ever when an exception comes from another process, like the one of BlockClosure>>#valueWithin:onTimeout:. It frees itself in the block of an #ensure:, and an exception that arrives as this block begins makes the process leave it. To take me and to free me is one assignment each, where nothing can interrupt a process.

Example:

	| lock |
	lock := WasmLock new.
	lock critical: [ lock critical: [ 3 + 4 ] ] ""7""

Instance variables:
- owner: the process that is in, or nil
- isAwaited: whether another process may wait for its turn
- waiting: the semaphore where it waits. A signal means that it can look again whether I am free
"
Class {
	#name : 'WasmLock',
	#superclass : 'Object',
	#instVars : [
		'owner',
		'isAwaited',
		'waiting'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'evaluating' }
WasmLock >> critical: aBlock [
	"Answer what the block answers, evaluated when no other process is in. A process that waited gets its turn before one of the same priority that comes back at once. One that was interrupted while it waited passes on the signal, which may have been for it."

	| process answer mustYield |
	process := Processor activeProcess.
	owner == process ifTrue: [ ^ aBlock value ].
	[
		self take: process.
		answer := aBlock value.
		mustYield := isAwaited.
		self free: process ] ifCurtailed: [
			isAwaited := true.
			self free: process ].
	mustYield ifTrue: [ Processor yield ].
	^ answer
]

{ #category : 'evaluating' }
WasmLock >> critical: aBlock ifBusy: anotherBlock [
	"Answer what the first block answers, or the second one when another process is in."

	(owner isNil or: [ owner == Processor activeProcess ]) ifFalse: [ ^ anotherBlock value ].
	^ self critical: aBlock
]

{ #category : 'private' }
WasmLock >> free: aProcess [

	owner == aProcess ifTrue: [ owner := nil ].
	isAwaited ifFalse: [ ^ self ].
	isAwaited := false.
	waiting signal
]

{ #category : 'initialization' }
WasmLock >> initialize [

	super initialize.
	isAwaited := false.
	waiting := Semaphore new
]

{ #category : 'private' }
WasmLock >> take: aProcess [
	"Nothing can come between a test with == and the assignment after it. Several processes can wait, and I do not count them: each one that waited supposes that there is another."

	[
		owner == nil ifTrue: [ owner := aProcess ].
		owner == aProcess ] whileFalse: [
			isAwaited := true.
			waiting wait.
			isAwaited := true ]
]
