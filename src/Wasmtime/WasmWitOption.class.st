"
I am the type of the values of WIT that can be absent. In Pharo nil stands for none, and the value itself for some.

When the value inside can be absent as well, nil would say too little. Then I answer a WasmSome with the value inside, and nil only when there is nothing at all. I take a WasmSome for each option.

Example:

	(WasmWitOption of: WasmWitString new) printString ""'option<string>'""

Instance variables:
- content: the type of the value
"
Class {
	#name : 'WasmWitOption',
	#superclass : 'WasmWitType',
	#instVars : [
		'content'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitOption class >> of: aType [

	^ self new
		  content: aType;
		  yourself
]

{ #category : 'reading' }
WasmWitOption class >> readFrom: anAddress with: aReader [

	^ self of: (aReader singleTypeFrom: #wasmtime_component_option_type_ty of: anAddress)
]

{ #category : 'accessing' }
WasmWitOption >> content [

	^ content
]

{ #category : 'initialization' }
WasmWitOption >> content: aType [

	content := aType
]

{ #category : 'testing' }
WasmWitOption >> includesNil [

	^ true
]

{ #category : 'comparing' }
WasmWitOption >> parts [

	^ { content }
]

{ #category : 'printing' }
WasmWitOption >> printOn: aStream [

	aStream << 'option<'.
	aStream print: content.
	aStream << '>'
]

{ #category : 'reading' }
WasmWitOption >> readContentAt: anAddress offset: anOffset with: aTransfer [

	| value |
	value := anAddress pointerAtOffset: anOffset.
	value isNull ifTrue: [ ^ nil ].
	value := content readAt: value offset: 0 with: aTransfer.
	^ content includesNil
		  ifTrue: [ WasmSome of: value ]
		  ifFalse: [ value ]
]

{ #category : 'accessing' }
WasmWitOption >> valueKind [

	^ 18
]

{ #category : 'writing' }
WasmWitOption >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	aTransfer startKind: self valueKind at: anAddress offset: anOffset.
	anObject ifNotNil: [
			aTransfer
				writeBoxOf: ((anObject isKindOf: WasmSome)
						 ifTrue: [ anObject value ]
						 ifFalse: [ anObject ])
				as: content
				to: anAddress
				offset: anOffset + ComponentValueContent ]
]
