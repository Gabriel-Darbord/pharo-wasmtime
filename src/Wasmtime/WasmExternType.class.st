"
I am the type of something that a module imports or exports. My subclasses are the kinds that exist: functions, globals, tables, memories and tags.

Example:

	(WasmModule fromText: '(module (memory (export ""data"") 1 4))') exports first type ""a WasmMemoryType(1 to: 4 pages)""
"
Class {
	#name : 'WasmExternType',
	#superclass : 'Object',
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'private' }
WasmExternType class >> castName [
	"The function of C that makes my type from a wasm_externtype_t."

	^ self subclassResponsibility
]

{ #category : 'reading' }
WasmExternType class >> kinds [
	"In the order of the numbers of wasm_externkind_enum."

	^ {
		  WasmFunctionType.
		  WasmGlobalType.
		  WasmTableType.
		  WasmMemoryType.
		  WasmTagType }
]

{ #category : 'reading' }
WasmExternType class >> readExternType: anAddress library: aLibrary [
	"The type that a wasm_externtype_t of C describes."

	| kind |
	kind := self kinds at: (aLibrary call: #wasm_externtype_kind with: { anAddress }) + 1.
	^ kind readFrom: (aLibrary call: kind castName with: { anAddress }) library: aLibrary
]

{ #category : 'reading' }
WasmExternType class >> readFrom: anAddress library: aLibrary [

	^ self new
		  readFrom: anAddress library: aLibrary;
		  yourself
]

{ #category : 'accessing' }
WasmExternType >> kindName [
	"What I am the type of, in one word."

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmExternType >> limitNamed: aName of: anAddress library: aLibrary [
	"The largest size, or nil when there is none."

	^ aLibrary allocate: 8 during: [ :result |
			  (aLibrary test: aName with: {
					   anAddress.
					   result }) ifTrue: [ result uint64AtOffset: 0 ] ]
]

{ #category : 'printing' }
WasmExternType >> printLimitsFrom: aMinimum to: aMaximum on: aStream [

	aStream << aMinimum asString.
	aMaximum ifNil: [ aStream << ' or more' ] ifNotNil: [ aStream << ' to: ' << aMaximum asString ]
]

{ #category : 'reading' }
WasmExternType >> readFrom: anAddress library: aLibrary [

	self subclassResponsibility
]
