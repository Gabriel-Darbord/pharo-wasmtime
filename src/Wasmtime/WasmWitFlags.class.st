"
I am the type of the flags of WIT: a value says for each of several names whether it is set. In Pharo a value of mine is a Set with the symbols of those that are set. I take any collection of names.

Example:

	(WasmWitFlags of: #(read write)) definition ""'flags { read, write }'""

Instance variables:
- flagNames: an array of symbols
"
Class {
	#name : 'WasmWitFlags',
	#superclass : 'WasmWitDefinedType',
	#instVars : [
		'flagNames'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitFlags class >> of: someSymbols [

	^ self new
		  flagNames: someSymbols;
		  yourself
]

{ #category : 'reading' }
WasmWitFlags class >> readFrom: anAddress with: aReader [

	^ self of:
		  (aReader namesOf: anAddress count: #wasmtime_component_flags_type_names_count nth: #wasmtime_component_flags_type_names_nth)
]

{ #category : 'accessing' }
WasmWitFlags >> flagNames [

	^ flagNames
]

{ #category : 'initialization' }
WasmWitFlags >> flagNames: someSymbols [

	flagNames := someSymbols
]

{ #category : 'accessing' }
WasmWitFlags >> keyword [

	^ 'flags'
]

{ #category : 'comparing' }
WasmWitFlags >> parts [

	^ flagNames
]

{ #category : 'printing' }
WasmWitFlags >> printPartsOn: aStream [

	aStream << (', ' join: flagNames)
]

{ #category : 'reading' }
WasmWitFlags >> readContentAt: anAddress offset: anOffset with: aTransfer [

	| names flags |
	names := anAddress pointerAtOffset: anOffset + VectorData.
	flags := Set new.
	0 to: (anAddress uint64AtOffset: anOffset) - 1 do: [ :index |
	flags add: (aTransfer textAt: names offset: index * VectorSize) asSymbol ].
	^ flags
]

{ #category : 'accessing' }
WasmWitFlags >> valueKind [

	^ 20
]

{ #category : 'writing' }
WasmWitFlags >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	| flags names |
	(anObject isCollection and: [ anObject isString not ]) ifFalse: [ ^ self refuse: anObject ].
	anObject do: [ :each | self placeOf: each in: flagNames of: 'flag' ].
	flags := flagNames select: [ :each | anObject includes: each ].
	names := aTransfer
		         newVector: #wasmtime_component_valflags_new_uninit
		         of: flags size
		         kind: self valueKind
		         at: anAddress
		         offset: anOffset.
	flags withIndexDo: [ :each :index | aTransfer writeText: each to: names offset: index - 1 * VectorSize ]
]
