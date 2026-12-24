"
I am the type of the enums of WIT: a value is one of several names. In Pharo a value of mine is a symbol.

Example:

	(WasmWitEnum of: #(small large)) definition ""'enum { small, large }'""

Instance variables:
- caseNames: an array of symbols
"
Class {
	#name : 'WasmWitEnum',
	#superclass : 'WasmWitDefinedType',
	#instVars : [
		'caseNames'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitEnum class >> of: someSymbols [

	^ self new
		  caseNames: someSymbols;
		  yourself
]

{ #category : 'reading' }
WasmWitEnum class >> readFrom: anAddress with: aReader [

	^ self of:
		  (aReader namesOf: anAddress count: #wasmtime_component_enum_type_names_count nth: #wasmtime_component_enum_type_names_nth)
]

{ #category : 'accessing' }
WasmWitEnum >> caseNames [

	^ caseNames
]

{ #category : 'initialization' }
WasmWitEnum >> caseNames: someSymbols [

	caseNames := someSymbols
]

{ #category : 'accessing' }
WasmWitEnum >> keyword [

	^ 'enum'
]

{ #category : 'comparing' }
WasmWitEnum >> parts [

	^ caseNames
]

{ #category : 'printing' }
WasmWitEnum >> printPartsOn: aStream [

	aStream << (', ' join: caseNames)
]

{ #category : 'reading' }
WasmWitEnum >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ (aTransfer textAt: anAddress offset: anOffset) asSymbol
]

{ #category : 'accessing' }
WasmWitEnum >> valueKind [

	^ 17
]

{ #category : 'writing' }
WasmWitEnum >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	self placeOf: anObject in: caseNames of: 'case'.
	aTransfer writeText: anObject to: anAddress offset: anOffset + ComponentValueContent.
	anAddress uint8AtOffset: anOffset put: self valueKind
]
