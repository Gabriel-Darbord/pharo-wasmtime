"
I am the type of a table, which holds references.

Example:

	WasmTableType of: #funcref from: 10 to: nil

Instance variables:
- element: the WasmReferenceType of its elements
- minimum: how many it has at first
- maximum: how many it can have, or nil when there is no limit
- is64: whether its indexes have 64 bits
"
Class {
	#name : 'WasmTableType',
	#superclass : 'WasmExternType',
	#instVars : [
		'element',
		'minimum',
		'maximum',
		'is64'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'private' }
WasmTableType class >> castName [

	^ #wasm_externtype_as_tabletype_const
]

{ #category : 'instance creation' }
WasmTableType class >> of: aType from: aMinimum to: aMaximumOrNil [

	^ self new
		  element: aType asWasmValueType minimum: aMinimum maximum: aMaximumOrNil;
		  yourself
]

{ #category : 'private' }
WasmTableType >> checkIsPossible [
	"C would answer null, and not say why."

	(element isReference and: [
		 (minimum between: 0 and: self largestSize) and: [ maximum isNil or: [ maximum between: minimum and: self largestSize ] ] ])
		ifFalse: [ self refuse ]
]

{ #category : 'accessing' }
WasmTableType >> element [

	^ element
]

{ #category : 'initialization' }
WasmTableType >> element: aType minimum: aNumber maximum: aNumberOrNil [

	element := aType.
	minimum := aNumber.
	maximum := aNumberOrNil.
	is64 := false
]

{ #category : 'accessing' }
WasmTableType >> is64 [

	^ is64
]

{ #category : 'accessing' }
WasmTableType >> kindName [

	^ 'table'
]

{ #category : 'private' }
WasmTableType >> largestSize [
	"In 32 bits."

	^ 16rFFFFFFFF
]

{ #category : 'accessing' }
WasmTableType >> maximum [

	^ maximum
]

{ #category : 'accessing' }
WasmTableType >> minimum [

	^ minimum
]

{ #category : 'printing' }
WasmTableType >> printOn: aStream [

	self printLimitsFrom: minimum to: maximum on: aStream.
	aStream << ' ' << element name
]

{ #category : 'reading' }
WasmTableType >> readFrom: anAddress library: aLibrary [

	self
		element: (WasmValueType readFrom: (aLibrary call: #wasm_tabletype_element with: { anAddress }) library: aLibrary)
		minimum: (aLibrary call: #wasmtime_tabletype_minimum with: { anAddress })
		maximum: (self limitNamed: #wasmtime_tabletype_maximum of: anAddress library: aLibrary).
	is64 := aLibrary test: #wasmtime_tabletype_is64 with: { anAddress }
]

{ #category : 'private' }
WasmTableType >> refuse [

	WasmArgumentError signal:
		('There can be no table of the type {1}. A table holds references, such as #externref. It has 0 to {2} elements, and its maximum is not below its minimum.'
			 format: {
					 self.
					 self largestSize })
]

{ #category : 'converting' }
WasmTableType >> withNativeFrom: anEngine do: aBlock [
	"Give the block a wasm_tabletype_t, which is freed afterwards. Its limits are a wasm_limits_t: two numbers of 32 bits, where the largest one says that there is no limit."

	| library native |
	self checkIsPossible.
	library := anEngine library.
	native := library allocate: LimitsSize during: [ :limits |
			          limits uint32AtOffset: 0 put: minimum.
			          limits uint32AtOffset: LimitsMaximum put: (maximum ifNil: [ self largestSize ]).
			          library call: #wasm_tabletype_new with: {
					          (element newNativeFrom: anEngine).
					          limits } ].
	native isNull ifTrue: [ self refuse ].
	^ [ aBlock value: native ] ensure: [ library call: #wasm_tabletype_delete with: { native } ]
]
