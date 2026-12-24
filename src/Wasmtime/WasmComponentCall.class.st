"
I am the common part of the calls that C makes for a component: to start it, and to call one of its functions. A WasmCall says how a call runs.

Before a call begins, the resources that were garbage collected are closed. After it, whatever ended it, the objects of Pharo that the component dropped are told so.

Example:

	| component |
	component := WasmComponent fromText: '(component)'.
	component instantiate names ""an empty array""

Instance variables:
- fuel: how much fuel the store had after the last slice
- waitStart: when the component began to wait for the system, or nil when it computes
"
Class {
	#name : 'WasmComponentCall',
	#superclass : 'WasmCall',
	#instVars : [
		'fuel',
		'waitStart'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'private' }
WasmComponentCall >> advance [
	"What my component printed goes to Pharo before a function of Pharo that it calls, and before my end."

	| isOver |
	isOver := super advance.
	store programRun ifNil: [ ^ isOver ].
	^ [
		  store programRun copyOutput.
		  isOver ]
		  on: Error
		  do: [ :error |
				  outcome ifNil: [ outcome := error ].
				  true ]
]

{ #category : 'running' }
WasmComponentCall >> evaluateBeside: aBlock [
	"Evaluate a block that uses the store in C. It is done inside my component while it waits for a function of Pharo, and beside it before the beginning and after the end."

	^ isHostDone
		  ifTrue: [ self performOutside: aBlock ]
		  ifFalse: [ self evaluate: aBlock ]
]

{ #category : 'accessing' }
WasmComponentCall >> future [

	^ future
]

{ #category : 'private' }
WasmComponentCall >> futureClass [

	^ WasmComponentFuture
]

{ #category : 'running' }
WasmComponentCall >> keepErrorOf: aBlock [
	"An error about a value is signalled at my end, as those of the component."

	aBlock
		on: WasmError
		do: [ :error | outcome := error ]
]

{ #category : 'private' }
WasmComponentCall >> newFutureForValues: aNumber [

	self newFutureOfSize: (WasmComponentFuture sizeFor: aNumber).
	future valueCount: aNumber.
	^ future
]

{ #category : 'private' }
WasmComponentCall >> outcomeFor: aFailure [

	^ aFailure asComponentErrorOr: WasmError
]

{ #category : 'private' }
WasmComponentCall >> pause [
	"Most files are there within one millisecond, so I ask again at once during this time. After that I wait longer and longer, up to 10 milliseconds, and the processor can rest."

	| elapsed |
	store programRun ifNil: [ ^ super pause ].
	store programRun copyOutput.
	waitStart ifNil: [ ^ super pause ].
	elapsed := Time microsecondClockValue - waitStart.
	elapsed < 1000 ifTrue: [ ^ super pause ].
	self waitUntil: Time millisecondClockValue + (elapsed // 10000 + 1 min: 10)
]

{ #category : 'running' }
WasmComponentCall >> run [
	"To ask for the context signals an error when the store is closed, before one about the arguments. What the user wrote for the end of a resource is evaluated when I am over, whatever ended me."

	| components |
	^ store critical: [
			  store context.
			  components := store components.
			  components
				  checkUsable;
				  closeAbandoned.
			  [ super run ] ensure: [ components dropObjects ] ]
]

{ #category : 'private' }
WasmComponentCall >> step [
	"A component with a WasmProgram can wait: for a clock, or for a file that another thread of Wasmtime reads. It uses no fuel then, and this is how I notice it."

	| isOver left |
	isOver := super step.
	store programRun ifNil: [ ^ isOver ].
	left := store nativeFuel.
	left = fuel
		ifTrue: [ waitStart ifNil: [ waitStart := Time microsecondClockValue ] ]
		ifFalse: [ waitStart := nil ].
	fuel := left.
	^ isOver
]

{ #category : 'accessing' }
WasmComponentCall >> store [

	^ store
]
