"
I am the type string of WIT. In Pharo my values are strings. The component gets the text in the encoding that it asked for.

Example:

	WasmWitString new printString ""'string'""
"
Class {
	#name : 'WasmWitString',
	#superclass : 'WasmWitType',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'testing' }
WasmWitString >> includes: aString [
	"A string of Pharo can hold characters that are none in Unicode. C takes them for granted, so I look."

	^ aString isByteString or: [ aString allSatisfy: [ :each | WasmWitCharacter includesCode: each asInteger ] ]
]

{ #category : 'printing' }
WasmWitString >> printOn: aStream [

	aStream << 'string'
]

{ #category : 'reading' }
WasmWitString >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ aTransfer textAt: anAddress offset: anOffset
]

{ #category : 'accessing' }
WasmWitString >> valueKind [

	^ 12
]

{ #category : 'writing' }
WasmWitString >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	(anObject isString and: [ self includes: anObject ]) ifFalse: [ ^ self refuse: anObject ].
	aTransfer writeText: anObject to: anAddress offset: anOffset + ComponentValueContent.
	anAddress uint8AtOffset: anOffset put: self valueKind
]
