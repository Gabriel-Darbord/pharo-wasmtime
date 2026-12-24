"
I am v128, the 16 bytes that a module works on at once. I take and answer a ByteArray of this size.

Example:

	WasmValueType named: #v128
"
Class {
	#name : 'WasmVectorType',
	#superclass : 'WasmValueType',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'writing' }
WasmVectorType >> write: anObject to: anAddress offset: anOffset in: aStore [

	((anObject isKindOf: ByteArray) and: [ anObject size = 16 ]) ifFalse: [ ^ self refuse: anObject ].
	anAddress uint8AtOffset: anOffset put: kind.
	anObject withIndexDo: [ :byte :index | anAddress uint8AtOffset: anOffset + ValueContent + index - 1 put: byte ]
]
