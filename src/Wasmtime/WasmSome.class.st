"
I say that there is a value, where nil alone would not be clear. WIT has values that can be absent twice, such as option<option<string>>. There nil is none, and `WasmSome of: nil` is some(none).

Example:

	(WasmSome of: nil) = (WasmSome of: nil) ""true""

Instance variables:
- value: what is there, which can be nil
"
Class {
	#name : 'WasmSome',
	#superclass : 'Object',
	#instVars : [
		'value'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmSome class >> of: anObject [

	^ self new
		  value: anObject;
		  yourself
]

{ #category : 'comparing' }
WasmSome >> = anObject [

	^ self class = anObject class and: [ value = anObject value ]
]

{ #category : 'comparing' }
WasmSome >> hash [

	^ self class hash bitXor: value hash
]

{ #category : 'printing' }
WasmSome >> printOn: aStream [

	aStream << 'some('.
	aStream print: value.
	aStream << ')'
]

{ #category : 'accessing' }
WasmSome >> value [

	^ value
]

{ #category : 'initialization' }
WasmSome >> value: anObject [

	value := anObject
]
