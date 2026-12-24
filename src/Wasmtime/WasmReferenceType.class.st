"
I am the type of a reference. nil is the null reference of each. Otherwise it depends on what I refer to:

- a function: a WasmFunction
- extern: any object of Pharo. The module keeps it and gives it back, and cannot look into it.
- any, eq, i31: an Integer of 31 bits for i31, and a WasmReference for an object that the module made
- exn: a WasmReference for an exception that the module threw

Example:

	WasmValueType named: #externref

A type that a module defines itself is concrete, such as a function with certain parameters. I say only that it is one: Wasmtime checks the rest. Two of them are equal for me when they have the same kind.

Instance variables:
- heapKind: what I refer to, one of WasmReferenceType class>>#heapKinds
- isNullable: whether nil belongs to me
"
Class {
	#name : 'WasmReferenceType',
	#superclass : 'WasmValueType',
	#instVars : [
		'heapKind',
		'isNullable'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'accessing' }
WasmReferenceType class >> allNullable [

	^ self shortNames keys collect: [ :each | self to: each isNullable: true ]
]

{ #category : 'accessing' }
WasmReferenceType class >> heapKinds [
	"What a reference can refer to, in the order of the numbers WASMTIME_HEAPTYPE_KIND in the headers of C."

	^ #( extern noextern func concreteFunc nofunc any none eq i31 array concreteArray struct concreteStruct exn noexn )
]

{ #category : 'reading' }
WasmReferenceType class >> readValueOfKind: aKind at: anAddress offset: anOffset in: aStore [
	"A null reference has no store. An object of Pharo has a ticket, and only an object that the module made itself has none."

	(anAddress uint64AtOffset: anOffset + ValueContent) = 0 ifTrue: [ ^ nil ].
	aKind = 5 ifTrue: [ ^ WasmFunction in: aStore native: (anAddress copyFrom: anOffset + ValueContent + 1 to: anOffset + ValueSize) ].
	aKind = 6 ifTrue: [ (aStore objectReferredAt: anAddress + (anOffset + ValueContent)) ifNotNil: [ :object | ^ object ] ].
	aKind = 7 ifTrue: [ (aStore smallIntegerReferredAt: anAddress + (anOffset + ValueContent)) ifNotNil: [ :integer | ^ integer ] ].
	^ WasmReference in: aStore readFrom: anAddress + anOffset
]

{ #category : 'accessing' }
WasmReferenceType class >> shortNames [

	^ {
		  (#extern -> 'externref').
		  (#noextern -> 'nullexternref').
		  (#func -> 'funcref').
		  (#nofunc -> 'nullfuncref').
		  (#any -> 'anyref').
		  (#none -> 'nullref').
		  (#eq -> 'eqref').
		  (#i31 -> 'i31ref').
		  (#array -> 'arrayref').
		  (#struct -> 'structref').
		  (#exn -> 'exnref').
		  (#noexn -> 'nullexnref') } asDictionary
]

{ #category : 'instance creation' }
WasmReferenceType class >> to: aHeapKind isNullable: aBoolean [
	"Such as #func."

	| name |
	name := aBoolean
		        ifTrue: [ self shortNames at: aHeapKind ifAbsent: [ '(ref null {1})' format: { aHeapKind } ] ]
		        ifFalse: [ '(ref {1})' format: { aHeapKind } ].
	^ (self name: name kind: 5)
		  heapKind: aHeapKind isNullable: aBoolean;
		  yourself
]

{ #category : 'accessing' }
WasmReferenceType >> heapKind [

	^ heapKind
]

{ #category : 'initialization' }
WasmReferenceType >> heapKind: aSymbol isNullable: aBoolean [

	heapKind := aSymbol.
	isNullable := aBoolean
]

{ #category : 'testing' }
WasmReferenceType >> isForExceptions [

	^ #( exn noexn ) includes: heapKind
]

{ #category : 'testing' }
WasmReferenceType >> isForFunctions [

	^ #( func nofunc concreteFunc ) includes: heapKind
]

{ #category : 'testing' }
WasmReferenceType >> isForObjectsOfPharo [

	^ #( extern noextern ) includes: heapKind
]

{ #category : 'accessing' }
WasmReferenceType >> isNullable [

	^ isNullable
]

{ #category : 'testing' }
WasmReferenceType >> isReference [

	^ true
]

{ #category : 'accessing' }
WasmReferenceType >> valueKind [
	"The number of WASMTIME_FUNCREF and the others, in a wasmtime_val_t."

	self isForFunctions ifTrue: [ ^ 5 ].
	self isForObjectsOfPharo ifTrue: [ ^ 6 ].
	^ self isForExceptions
		  ifTrue: [ 8 ]
		  ifFalse: [ 7 ]
]

{ #category : 'writing' }
WasmReferenceType >> write: anObject to: anAddress offset: anOffset in: aStore [
	"Whether the reference has the right concrete type is checked by Wasmtime."

	anAddress uint8AtOffset: anOffset put: self valueKind.
	anObject ifNil: [
			isNullable ifFalse: [ ^ self refuse: anObject ].
			^ anAddress uint64AtOffset: anOffset + ValueContent put: 0 ].
	self isForFunctions ifTrue: [
			^ self
				  writeFunction: anObject
				  to: anAddress
				  offset: anOffset
				  in: aStore ].
	(anObject isKindOf: WasmReference) ifTrue: [
			^ self
				  writeReference: anObject
				  to: anAddress
				  offset: anOffset
				  in: aStore ].
	self isForObjectsOfPharo ifTrue: [ ^ aStore refer: anObject at: anAddress + (anOffset + ValueContent) ].
	(self isForExceptions not and: [ anObject isInteger and: [ anObject between: (2 ** 30) negated and: 2 ** 31 - 1 ] ]) ifFalse: [
		^ self refuse: anObject ].
	aStore referToSmallInteger: anObject at: anAddress + (anOffset + ValueContent)
]

{ #category : 'private' }
WasmReferenceType >> writeDetailsTo: anAddress [

	(heapKind beginsWith: 'concrete') ifTrue: [
		WasmArgumentError signal: ('The type {1} is made by a module, and cannot be made here.' format: { name }) ].
	super writeDetailsTo: anAddress.
	anAddress uint8AtOffset: ValueTypeNullable put: isNullable asBit.
	anAddress uint8AtOffset: ValueTypeHeapKind put: (self class heapKinds indexOf: heapKind) - 1
]

{ #category : 'writing' }
WasmReferenceType >> writeFunction: anObject to: anAddress offset: anOffset in: aStore [

	(anObject isKindOf: WasmFunction) ifFalse: [ ^ self refuse: anObject ].
	anObject checkStore: aStore.
	anObject writeNativeTo: anAddress offset: anOffset + ValueContent
]

{ #category : 'writing' }
WasmReferenceType >> writeReference: aReference to: anAddress offset: anOffset in: aStore [

	aReference valueKind = self valueKind ifFalse: [
			self isForObjectsOfPharo ifTrue: [ ^ aStore refer: aReference at: anAddress + (anOffset + ValueContent) ].
			^ self refuse: aReference ].
	aReference checkStore: aStore.
	aReference copyTo: anAddress + anOffset
]
