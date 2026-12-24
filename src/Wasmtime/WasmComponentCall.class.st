"
I am the common part of the calls that C makes for a component: to start it, and to call one of its functions. A WasmCall says how a call runs.

Before a call begins, the resources that were garbage collected are closed. After it, whatever ended it, the objects of Pharo that the component dropped are told so.

Example:

	| component |
	component := WasmComponent fromText: '(component)'.
	component instantiate names ""an empty array""
"
Class {
	#name : 'WasmComponentCall',
	#superclass : 'WasmCall',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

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

{ #category : 'running' }
WasmComponentCall >> run [
	"What the user wrote for the end of a resource is evaluated when I am over, whatever ended me."

	| components |
	^ store critical: [
			  components := store components.
			  components
				  checkUsable;
				  closeAbandoned.
			  [ super run ] ensure: [ components dropObjects ] ]
]

{ #category : 'accessing' }
WasmComponentCall >> store [

	^ store
]
