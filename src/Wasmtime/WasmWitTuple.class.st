"
I am the type of the tuples of WIT: a fixed number of values, each with its own type. In Pharo a value of mine is an array.

Example:

	(WasmWitTuple of: { WasmWitString new. WasmWitBoolean new }) printString ""'tuple<string, bool>'""

Instance variables:
- elements: the types of the values, an array
"
Class {
	#name : 'WasmWitTuple',
	#superclass : 'WasmWitType',
	#instVars : [
		'elements'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitTuple class >> of: someTypes [

	^ self new
		  elements: someTypes;
		  yourself
]

{ #category : 'reading' }
WasmWitTuple class >> readFrom: anAddress with: aReader [

	^ self of:
		  (aReader typesOf: anAddress count: #wasmtime_component_tuple_type_types_count nth: #wasmtime_component_tuple_type_types_nth)
]

{ #category : 'accessing' }
WasmWitTuple >> elements [

	^ elements
]

{ #category : 'initialization' }
WasmWitTuple >> elements: someTypes [

	elements := someTypes
]

{ #category : 'comparing' }
WasmWitTuple >> parts [

	^ elements
]

{ #category : 'printing' }
WasmWitTuple >> printOn: aStream [

	aStream << 'tuple<'.
	elements do: [ :each | aStream print: each ] separatedBy: [ aStream << ', ' ].
	aStream << '>'
]

{ #category : 'reading' }
WasmWitTuple >> readContentAt: anAddress offset: anOffset with: aTransfer [

	| values |
	values := anAddress pointerAtOffset: anOffset + VectorData.
	^ elements withIndexCollect: [ :type :index | type readAt: values offset: index - 1 * ComponentValueSize with: aTransfer ]
]

{ #category : 'accessing' }
WasmWitTuple >> valueKind [

	^ 15
]

{ #category : 'writing' }
WasmWitTuple >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	| values index |
	(anObject isCollection and: [ anObject isSequenceable and: [ anObject size = elements size ] ]) ifFalse: [
		^ self refuse: anObject ].
	values := aTransfer
		          newVector: #wasmtime_component_valtuple_new_uninit
		          of: elements size
		          kind: self valueKind
		          at: anAddress
		          offset: anOffset.
	index := 0.
	[
		elements with: anObject do: [ :type :each |
				type
					write: each
					to: values
					offset: index * ComponentValueSize
					with: aTransfer.
				index := index + 1 ] ]
		on: WasmValueError
		do: [ :error | error passFrom: 'part ' , (index + 1) asString ]
]
