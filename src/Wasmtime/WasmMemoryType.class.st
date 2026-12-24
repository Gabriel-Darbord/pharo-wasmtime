"
I am the type of a memory. Its size is counted in pages, which have 65536 bytes unless the module says otherwise.

Example:

	WasmMemoryType from: 1 to: 4

Instance variables:
- minimum: how many pages it has at first
- maximum: how many it can have, or nil when the module sets no limit
- is64: whether its addresses have 64 bits
- isShared: whether several threads can use it, which this binding does not support
- pageSize: how many bytes a page has
"
Class {
	#name : 'WasmMemoryType',
	#superclass : 'WasmExternType',
	#instVars : [
		'minimum',
		'maximum',
		'is64',
		'isShared',
		'pageSize'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'private' }
WasmMemoryType class >> castName [

	^ #wasm_externtype_as_memorytype_const
]

{ #category : 'instance creation' }
WasmMemoryType class >> from: aMinimum to: aMaximumOrNil [
	"In pages of 65536 bytes."

	^ self new
		  minimum: aMinimum maximum: aMaximumOrNil;
		  yourself
]

{ #category : 'private' }
WasmMemoryType >> checkIsNumber: aNumber [
	"In 64 bits. Wasmtime says what else is wrong with a type."

	(aNumber isInteger and: [ aNumber between: 0 and: 16rFFFFFFFFFFFFFFFF ]) ifFalse: [
		WasmArgumentError signal: ('A memory cannot have {1} pages.' format: { aNumber }) ]
]

{ #category : 'initialization' }
WasmMemoryType >> initialize [

	super initialize.
	is64 := false.
	isShared := false.
	pageSize := 65536
]

{ #category : 'accessing' }
WasmMemoryType >> is64 [

	^ is64
]

{ #category : 'accessing' }
WasmMemoryType >> isShared [

	^ isShared
]

{ #category : 'accessing' }
WasmMemoryType >> kindName [

	^ 'memory'
]

{ #category : 'accessing' }
WasmMemoryType >> maximum [

	^ maximum
]

{ #category : 'accessing' }
WasmMemoryType >> minimum [

	^ minimum
]

{ #category : 'initialization' }
WasmMemoryType >> minimum: aNumber maximum: aNumberOrNil [

	minimum := aNumber.
	maximum := aNumberOrNil
]

{ #category : 'accessing' }
WasmMemoryType >> pageSize [

	^ pageSize
]

{ #category : 'printing' }
WasmMemoryType >> printOn: aStream [

	self printLimitsFrom: minimum to: maximum on: aStream.
	aStream << ' pages'.
	pageSize = 65536 ifFalse: [ aStream << ' of ' << pageSize asString << ' bytes' ]
]

{ #category : 'reading' }
WasmMemoryType >> readFrom: anAddress library: aLibrary [

	self
		minimum: (aLibrary call: #wasmtime_memorytype_minimum with: { anAddress })
		maximum: (self limitNamed: #wasmtime_memorytype_maximum of: anAddress library: aLibrary).
	is64 := aLibrary test: #wasmtime_memorytype_is64 with: { anAddress }.
	isShared := aLibrary test: #wasmtime_memorytype_isshared with: { anAddress }.
	pageSize := aLibrary call: #wasmtime_memorytype_page_size with: { anAddress }
]

{ #category : 'converting' }
WasmMemoryType >> withNativeFrom: anEngine do: aBlock [
	"Give the block a wasm_memorytype_t, which is freed afterwards."

	| library native |
	self checkIsNumber: minimum.
	maximum ifNotNil: [ self checkIsNumber: maximum ].
	library := anEngine library.
	native := library allocate: 8 during: [ :result |
			          library check: #wasmtime_memorytype_new with: {
					          minimum.
					          maximum isNotNil asBit.
					          (maximum ifNil: [ 0 ]).
					          is64 asBit.
					          isShared asBit.
					          (pageSize highBit - 1).
					          result }.
			          result pointerAtOffset: 0 ].
	^ [ aBlock value: native ] ensure: [ library call: #wasm_memorytype_delete with: { native } ]
]
