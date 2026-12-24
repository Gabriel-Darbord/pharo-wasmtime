"
I am f32 or f64. I take any number and answer a Float. An f32 keeps about 7 digits of it.

Example:

	WasmValueType named: #f64
"
Class {
	#name : 'WasmFloatType',
	#superclass : 'WasmValueType',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'writing' }
WasmFloatType >> write: anObject to: anAddress offset: anOffset in: aStore [

	anObject isNumber ifFalse: [ ^ self refuse: anObject ].
	anAddress uint8AtOffset: anOffset put: kind.
	kind = 2
		ifTrue: [ anAddress float32AtOffset: anOffset + ValueContent put: anObject asFloat ]
		ifFalse: [ anAddress float64AtOffset: anOffset + ValueContent put: anObject asFloat ]
]
