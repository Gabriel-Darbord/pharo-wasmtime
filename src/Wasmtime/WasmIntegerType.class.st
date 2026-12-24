"
I am i32 or i64. A module does not say whether an integer has a sign: I take both forms, such as -1 and 4294967295 for i32, and answer the one with a sign.

Example:

	(WasmValueType named: #i32) signed: 4294967295 ""-1""

Instance variables:
- limit: the first number that is too large, such as 2 ** 32
"
Class {
	#name : 'WasmIntegerType',
	#superclass : 'WasmValueType',
	#instVars : [
		'limit'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'reading' }
WasmIntegerType class >> readInt64At: anAddress offset: anOffset [
	"Not with #int64AtOffset:, because its primitive in the VM (638) is wrong for an ExternalAddress: it cuts the numbers between 2 ** 60 and 2 ** 61, and those as far below zero."

	^ (anAddress int32AtOffset: anOffset + 4) << 32 + (anAddress uint32AtOffset: anOffset)
]

{ #category : 'testing' }
WasmIntegerType >> includes: anObject [

	^ anObject isInteger and: [ anObject < limit and: [ anObject * 2 >= limit negated ] ]
]

{ #category : 'initialization' }
WasmIntegerType >> limit: aNumber [

	limit := aNumber
]

{ #category : 'converting' }
WasmIntegerType >> signed: anInteger [
	"The same bits, read as a number with a sign."

	^ anInteger * 2 < limit
		  ifTrue: [ anInteger ]
		  ifFalse: [ anInteger - limit ]
]

{ #category : 'writing' }
WasmIntegerType >> write: anObject to: anAddress offset: anOffset in: aStore [

	(self includes: anObject) ifFalse: [ ^ self refuse: anObject ].
	anAddress uint8AtOffset: anOffset put: kind.
	anAddress int64AtOffset: anOffset + ValueContent put: (self signed: anObject)
]
