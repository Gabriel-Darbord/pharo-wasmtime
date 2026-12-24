"
I am an object of Pharo that a component has, for good or for the time of a call.

Example:

	(WasmGivenObject new object: 5 isOwned: true dropper: [ :number | number ]) hasEnd ""true""

Instance variables:
- object: the object
- isOwned: whether the component has it for good, and drops it when it does not need it any more
- dropper: what to evaluate then with the object, or nil
"
Class {
	#name : 'WasmGivenObject',
	#superclass : 'Object',
	#instVars : [
		'object',
		'isOwned',
		'dropper'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'evaluating' }
WasmGivenObject >> drop [

	dropper valueWithArguments: { object }
]

{ #category : 'testing' }
WasmGivenObject >> hasEnd [
	"Whether something is to do when no component has me any more."

	^ isOwned and: [ dropper isNotNil ]
]

{ #category : 'testing' }
WasmGivenObject >> isOwned [

	^ isOwned
]

{ #category : 'accessing' }
WasmGivenObject >> object [

	^ object
]

{ #category : 'initialization' }
WasmGivenObject >> object: anObject isOwned: aBoolean dropper: aBlockOrNil [

	object := anObject.
	isOwned := aBoolean.
	dropper := aBlockOrNil
]
