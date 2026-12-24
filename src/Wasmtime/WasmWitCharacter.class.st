"
I am the type char of WIT: a character of Unicode. In Pharo my values are characters.

Example:

	WasmWitCharacter new printString ""'char'""
"
Class {
	#name : 'WasmWitCharacter',
	#superclass : 'WasmWitType',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'testing' }
WasmWitCharacter class >> includesCode: aNumber [
	"The numbers from 16rD800 to 16rDFFF are no characters. UTF-16 uses them in pairs."

	^ aNumber < 16rD800 or: [ aNumber between: 16rE000 and: 16r10FFFF ]
]

{ #category : 'printing' }
WasmWitCharacter >> printOn: aStream [

	aStream << 'char'
]

{ #category : 'reading' }
WasmWitCharacter >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ Character value: (anAddress uint32AtOffset: anOffset)
]

{ #category : 'accessing' }
WasmWitCharacter >> valueKind [

	^ 11
]

{ #category : 'writing' }
WasmWitCharacter >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	(anObject isCharacter and: [ self class includesCode: anObject asInteger ]) ifFalse: [ ^ self refuse: anObject ].
	anAddress uint32AtOffset: anOffset + ComponentValueContent put: anObject asInteger.
	anAddress uint8AtOffset: anOffset put: self valueKind
]
