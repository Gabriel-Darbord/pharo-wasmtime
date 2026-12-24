"
I am a table of a module: a list of references, such as the functions that it calls by their number. My indexes begin with 0, as the module counts them.

Example:

	| table |
	table := ((WasmModule fromText: '(module (table (export ""things"") 4 externref))') instantiate) at: 'things'.
	table at: 0 put: 'any object'.
	table at: 0. ""'any object'""
	table size ""4""
"
Class {
	#name : 'WasmTable',
	#superclass : 'WasmExtern',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmTable class >> in: aStore type: aType value: anObject [
	"A new table, to give to modules, with the object at each place. The type is a WasmTableType."

	| library |
	library := aStore library.
	^ aStore evaluate: [
			  library allocate: ValueSize + TableSize during: [ :native |
					  [
						  aType element
							  write: anObject
							  to: native
							  offset: 0
							  in: aStore.
						  aType withNativeFrom: aStore engine do: [ :nativeType |
								  library
									  check: #wasmtime_table_new
									  with: {
											  aStore context.
											  nativeType.
											  native.
											  (native + ValueSize) }
									  orSignal: WasmLimitError ] ] ensure: [ library call: #wasmtime_val_unroot with: { native } ].
					  self in: aStore native: (native copyFrom: ValueSize + 1 to: ValueSize + TableSize) ] ]
]

{ #category : 'accessing' }
WasmTable class >> kind [

	^ 2
]

{ #category : 'converting' }
WasmTable >> asArray [

	^ (0 to: self size - 1) collect: [ :index | self at: index ]
]

{ #category : 'accessing' }
WasmTable >> at: anIndex [
	"What is at this place, or nil. The first place is 0."

	self checkIndex: anIndex.
	^ store evaluate: [
			  store library allocate: ValueSize during: [ :result |
					  store library call: #wasmtime_table_get with: {
							  store context.
							  nativeAddress.
							  anIndex.
							  result }.
					  [ WasmValueType readValueAt: result offset: 0 in: store ] ensure: [
						  store library call: #wasmtime_val_unroot with: { result } ] ] ]
]

{ #category : 'accessing' }
WasmTable >> at: anIndex put: anObject [

	self checkIndex: anIndex.
	self withNativeElement: anObject do: [ :value |
			store library check: #wasmtime_table_set with: {
					store context.
					nativeAddress.
					anIndex.
					value } ].
	^ anObject
]

{ #category : 'private' }
WasmTable >> checkIndex: anIndex [

	(anIndex isInteger and: [ anIndex between: 0 and: self size - 1 ]) ifFalse: [
			SubscriptOutOfBounds
				signalFor: anIndex
				lowerBound: 0
				upperBound: self size - 1
				in: self ]
]

{ #category : 'enumerating' }
WasmTable >> do: aBlock [

	0 to: self size - 1 do: [ :index | aBlock value: (self at: index) ]
]

{ #category : 'accessing' }
WasmTable >> growBy: aNumber with: anObject [
	"Add places that hold the object. Answer the old size."

	^ self withNativeElement: anObject do: [ :value |
			  store library
				  check: #wasmtime_table_grow
				  with: {
						  store context.
						  nativeAddress.
						  aNumber.
						  value.
						  (value + ValueSize) }
				  orSignal: WasmLimitError.
			  value uint64AtOffset: ValueSize ]
]

{ #category : 'accessing' }
WasmTable >> kindName [

	^ 'table'
]

{ #category : 'accessing' }
WasmTable >> size [

	^ store evaluate: [
			  store library call: #wasmtime_table_size with: {
					  store context.
					  nativeAddress } ]
]

{ #category : 'private' }
WasmTable >> withNativeElement: anObject do: aBlock [

	| element |
	element := self type element.
	^ store evaluate: [
			  store library allocate: ValueSize + 8 during: [ :value |
					  [
						  element
							  write: anObject
							  to: value
							  offset: 0
							  in: store.
						  aBlock value: value ] ensure: [ store library call: #wasmtime_val_unroot with: { value } ] ] ]
]
