"
I am the type bool of WIT. In Pharo my values are true and false.

Example:

	WasmWitBoolean new printString ""'bool'""
"
Class {
	#name : 'WasmWitBoolean',
	#superclass : 'WasmWitType',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'printing' }
WasmWitBoolean >> printOn: aStream [

	aStream << 'bool'
]

{ #category : 'reading' }
WasmWitBoolean >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ (anAddress uint8AtOffset: anOffset) ~= 0
]

{ #category : 'accessing' }
WasmWitBoolean >> valueKind [

	^ 0
]

{ #category : 'writing' }
WasmWitBoolean >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	(anObject == true or: [ anObject == false ]) ifFalse: [ ^ self refuse: anObject ].
	anAddress uint8AtOffset: anOffset + ComponentValueContent put: anObject asBit.
	anAddress uint8AtOffset: anOffset put: self valueKind
]
