"
I am one block that a process, my client, gives to a WasmWorker. My client waits until I am over.

A client that is interrupted before the worker began me cancels me. After that it is too late, and it waits for my end. Whether I begin or am cancelled is decided by a test with == and an assignment, where no process can come in between.

I am made by WasmWorker>>#evaluate:. Example:

	(WasmTask block: [ 3 + 4 ] for: Processor activeProcess)
		begin;
		evaluate;
		end;
		result ""7""

Instance variables:
- block: what to evaluate
- client: the process that waits for me
- clientPriority: its own priority, while the worker gave it another one
- state: nil, #begun, #cancelled or #over
- answer: what the block answered
- failure: the error that ended the block, or nil
- isOver: the semaphore that tells my client about my end
"
Class {
	#name : 'WasmTask',
	#superclass : 'Object',
	#instVars : [
		'block',
		'client',
		'clientPriority',
		'state',
		'answer',
		'failure',
		'isOver'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'instance creation' }
WasmTask class >> block: aBlock for: aProcess [

	^ self new
		  block: aBlock client: aProcess;
		  yourself
]

{ #category : 'evaluating' }
WasmTask >> begin [
	"Answer whether I can be evaluated: my client did not cancel me."

	state == nil ifTrue: [ state := #begun ].
	^ state == #begun
]

{ #category : 'initialization' }
WasmTask >> block: aBlock client: aProcess [

	block := aBlock.
	client := aProcess
]

{ #category : 'evaluating' }
WasmTask >> cancel [
	"Answer whether I will never be evaluated."

	state == nil ifTrue: [ state := #cancelled ].
	^ state == #cancelled
]

{ #category : 'accessing' }
WasmTask >> client [

	^ client
]

{ #category : 'accessing' }
WasmTask >> clientPriority [

	^ clientPriority
]

{ #category : 'accessing' }
WasmTask >> clientPriority: aPriority [

	clientPriority := aPriority
]

{ #category : 'evaluating' }
WasmTask >> end [
	"Let my client go on. When it is suspended, it finds the signal later."

	state := #over.
	isOver signal
]

{ #category : 'evaluating' }
WasmTask >> evaluate [
	"An error waits for my client."

	[ answer := block value ]
		on: Error
		do: [ :error | failure := error ]
]

{ #category : 'initialization' }
WasmTask >> initialize [

	super initialize.
	isOver := Semaphore new
]

{ #category : 'testing' }
WasmTask >> isAwaited [
	"Whether my client waits now. It does not when it is suspended or was interrupted."

	^ isOver isNotEmpty
]

{ #category : 'testing' }
WasmTask >> isOver [

	^ state == #over
]

{ #category : 'accessing' }
WasmTask >> result [
	"What the block answered. Its error is signalled here, in the process of my client."

	failure ifNotNil: [ failure signal ].
	^ answer
]

{ #category : 'evaluating' }
WasmTask >> wait [
	"Wait for my end, or for nothing: my client looks whether I am over."

	isOver wait
]
