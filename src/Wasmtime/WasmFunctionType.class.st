"
I am the type of a function: the types of what it takes and of what it answers. A function of WebAssembly can answer nothing, or several values.

Example:

	WasmFunctionType from: #( i32 i32 ) to: #( i32 )

Instance variables:
- parameters, results: arrays of WasmValueType
"
Class {
	#name : 'WasmFunctionType',
	#superclass : 'WasmExternType',
	#instVars : [
		'parameters',
		'results'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'private' }
WasmFunctionType class >> castName [

	^ #wasm_externtype_as_functype_const
]

{ #category : 'instance creation' }
WasmFunctionType class >> from: parameterTypes to: resultTypes [
	"Each type is a WasmValueType or its name, such as #i32."

	^ self new
		  parameters: (parameterTypes collect: [ :each | each asWasmValueType ])
		  results: (resultTypes collect: [ :each | each asWasmValueType ]);
		  yourself
]

{ #category : 'comparing' }
WasmFunctionType >> = anObject [

	^ self class = anObject class and: [ parameters = anObject parameters and: [ results = anObject results ] ]
]

{ #category : 'comparing' }
WasmFunctionType >> hash [

	^ parameters hash bitXor: results hash
]

{ #category : 'accessing' }
WasmFunctionType >> kindName [

	^ 'function'
]

{ #category : 'accessing' }
WasmFunctionType >> parameters [

	^ parameters
]

{ #category : 'initialization' }
WasmFunctionType >> parameters: parameterTypes results: resultTypes [

	parameters := parameterTypes asArray.
	results := resultTypes asArray
]

{ #category : 'printing' }
WasmFunctionType >> printOn: aStream [
	"Such as: (i32 i32) -> (i32)"

	aStream << '(' << (' ' join: (parameters collect: [ :each | each name ])) << ') -> ('
	<< (' ' join: (results collect: [ :each | each name ])) << ')'
]

{ #category : 'values' }
WasmFunctionType >> read: aCount valuesAt: anAddress offset: anOffset in: aStore [

	^ (1 to: aCount) collect: [ :index | WasmValueType readValueAt: anAddress offset: anOffset + ((index - 1) * ValueSize) in: aStore ]
]

{ #category : 'reading' }
WasmFunctionType >> readFrom: anAddress library: aLibrary [

	self
		parameters: (self typesIn: (aLibrary call: #wasm_functype_params with: { anAddress }) library: aLibrary)
		results: (self typesIn: (aLibrary call: #wasm_functype_results with: { anAddress }) library: aLibrary)
]

{ #category : 'private' }
WasmFunctionType >> release: types at: anAddress offset: anOffset library: aLibrary [
	"Wasmtime keeps what a reference refers to until the reference is given back."

	types withIndexDo: [ :type :index |
		type isReference ifTrue: [ aLibrary call: #wasmtime_val_unroot with: { (anAddress + (anOffset + ((index - 1) * ValueSize))) } ] ]
]

{ #category : 'values' }
WasmFunctionType >> releaseArgumentsAt: anAddress offset: anOffset library: aLibrary [

	self
		release: parameters
		at: anAddress
		offset: anOffset
		library: aLibrary
]

{ #category : 'values' }
WasmFunctionType >> releaseResultsAt: anAddress offset: anOffset library: aLibrary [

	self
		release: results
		at: anAddress
		offset: anOffset
		library: aLibrary
]

{ #category : 'accessing' }
WasmFunctionType >> results [

	^ results
]

{ #category : 'private' }
WasmFunctionType >> typesIn: aVector library: aLibrary [

	^ (aLibrary addressesOfVector: aVector) collect: [ :each | WasmValueType readFrom: each library: aLibrary ]
]

{ #category : 'converting' }
WasmFunctionType >> withNativeFrom: anEngine do: aBlock [
	"Give the block a wasm_functype_t, which is freed afterwards."

	| library native |
	library := anEngine library.
	native := library allocate: 2 * VectorSize during: [ :vectors |
			          self writeVectorOf: parameters to: vectors from: anEngine.
			          self writeVectorOf: results to: vectors + VectorSize from: anEngine.
			          library call: #wasm_functype_new with: {
					          vectors.
					          (vectors + VectorSize) } ].
	^ [ aBlock value: native ] ensure: [ library call: #wasm_functype_delete with: { native } ]
]

{ #category : 'private' }
WasmFunctionType >> write: aCollection as: types to: anAddress offset: anOffset in: aStore [

	types withIndexDo: [ :type :index |
			type
				write: (aCollection at: index)
				to: anAddress
				offset: anOffset + ((index - 1) * ValueSize)
				in: aStore ]
]

{ #category : 'values' }
WasmFunctionType >> writeArguments: aCollection to: anAddress offset: anOffset in: aStore [

	self
		write: aCollection
		as: parameters
		to: anAddress
		offset: anOffset
		in: aStore
]

{ #category : 'values' }
WasmFunctionType >> writeResult: anObject to: anAddress in: aStore [
	"What a function of Pharo answered: anything for no result, the value for one, an array for several."

	results ifEmpty: [ ^ self ].
	results size = 1 ifTrue: [
			^ results first
				  write: anObject
				  to: anAddress
				  offset: 0
				  in: aStore ].
	(anObject isCollection and: [ anObject isSequenceable and: [ anObject size = results size ] ]) ifFalse: [
			WasmArgumentError signal: ('A function with the type {1} answered {2}, and must answer an array of {3} values.' format: {
						 self.
						 (anObject printString truncateWithElipsisTo: 100).
						 results size }) ].
	self
		write: anObject
		as: results
		to: anAddress
		offset: 0
		in: aStore
]

{ #category : 'private' }
WasmFunctionType >> writeVectorOf: types to: anAddress from: anEngine [
	"Fill a wasm_valtype_vec_t, which takes the types."

	| natives |
	natives := types collect: [ :each | each newNativeFrom: anEngine ].
	anEngine library allocate: types size * 8 + 8 during: [ :list |
			natives withIndexDo: [ :native :index | list pointerAtOffset: (index - 1) * 8 put: native ].
			anEngine library call: #wasm_valtype_vec_new with: {
					anAddress.
					types size.
					list } ]
]
