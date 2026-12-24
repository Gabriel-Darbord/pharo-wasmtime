"
I am the type of the variants of WIT: a value is one of several cases, and a case can carry a value. In Pharo a value of mine is a symbol for a case alone, and an association for a case with its value.

Example:

	| shape |
	shape := WasmWitVariant of: { #circle -> (WasmWitInteger named: 'u32'). #nothing -> nil }.
	shape definition ""'variant { circle(u32), nothing }'""

Values of this type are #nothing and #circle -> 5.

Instance variables:
- caseNames: an array of symbols
- caseTypes: an array of WasmWitType, with nil for a case alone
"
Class {
	#name : 'WasmWitVariant',
	#superclass : 'WasmWitDefinedType',
	#instVars : [
		'caseNames',
		'caseTypes'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitVariant class >> of: someAssociations [
	"The name of each case, a symbol, with its type, or with nil for a case alone."

	^ self new
		  cases: someAssociations;
		  yourself
]

{ #category : 'reading' }
WasmWitVariant class >> readFrom: anAddress with: aReader [

	^ self of: (aReader casesOf: anAddress)
]

{ #category : 'accessing' }
WasmWitVariant >> caseNames [

	^ caseNames
]

{ #category : 'accessing' }
WasmWitVariant >> caseTypes [

	^ caseTypes
]

{ #category : 'initialization' }
WasmWitVariant >> cases: someAssociations [

	caseNames := someAssociations collect: [ :each | each key ].
	caseTypes := someAssociations collect: [ :each | each value ]
]

{ #category : 'accessing' }
WasmWitVariant >> keyword [

	^ 'variant'
]

{ #category : 'comparing' }
WasmWitVariant >> parts [

	^ {
		  caseNames.
		  caseTypes }
]

{ #category : 'printing' }
WasmWitVariant >> printPartsOn: aStream [

	caseNames with: caseTypes do: [ :caseName :type |
			caseName == caseNames first ifFalse: [ aStream << ', ' ].
			aStream << caseName.
			type ifNotNil: [
					aStream << '('.
					aStream print: type.
					aStream << ')' ] ]
]

{ #category : 'reading' }
WasmWitVariant >> readContentAt: anAddress offset: anOffset with: aTransfer [

	| caseName type |
	caseName := (aTransfer textAt: anAddress offset: anOffset) asSymbol.
	type := caseTypes at: (caseNames indexOf: caseName).
	type ifNil: [ ^ caseName ].
	^ caseName -> (type readAt: (anAddress pointerAtOffset: anOffset + VariantPayload) offset: 0 with: aTransfer)
]

{ #category : 'private' }
WasmWitVariant >> refuseCase: aName with: aTypeOrNil [

	WasmValueError signalReason:
		(aTypeOrNil ifNil: [ 'the case {1} takes no value: give the symbol alone.' format: { aName } ] ifNotNil: [
				 'the case {1} takes a value of type {2}: give an association.' format: {
						 aName.
						 aTypeOrNil } ])
]

{ #category : 'accessing' }
WasmWitVariant >> valueKind [

	^ 16
]

{ #category : 'writing' }
WasmWitVariant >> write: anObject to: anAddress offset: anOffset with: aTransfer [
	"A case that carries a value needs an association, even when the value is nil."

	| hasValue caseName type |
	hasValue := anObject isKindOf: Association.
	caseName := hasValue
		            ifTrue: [ anObject key ]
		            ifFalse: [ anObject ].
	type := caseTypes at: (self placeOf: caseName in: caseNames of: 'case').
	hasValue = type isNotNil ifFalse: [ self refuseCase: caseName with: type ].
	aTransfer startKind: self valueKind at: anAddress offset: anOffset.
	aTransfer writeText: caseName to: anAddress offset: anOffset + ComponentValueContent.
	type ifNotNil: [
			[
				aTransfer
					writeBoxOf: anObject value
					as: type
					to: anAddress
					offset: anOffset + ComponentValueContent + VariantPayload ]
				on: WasmValueError
				do: [ :error | error passFrom: 'case ' , caseName ] ]
]
