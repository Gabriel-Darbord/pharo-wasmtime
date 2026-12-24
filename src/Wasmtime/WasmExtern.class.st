"
I am something that an instance exports. My subclasses are the kinds that exist.

Example:

	((WasmModule fromText: '(module (memory (export ""data"") 1))') instantiate at: 'data') type

Instance variables:
- store: the WasmStore that I live in. I belong to it, and it refuses me in another one.
- native: the bytes that Wasmtime finds me by, such as those of a wasmtime_memory_t. They are the union in a wasmtime_extern_t.
- nativeAddress: where these bytes are in memory. They do not move.
- type: my WasmExternType, or nil until somebody asks for it
"
Class {
	#name : 'WasmExtern',
	#superclass : 'Object',
	#instVars : [
		'store',
		'native',
		'type',
		'nativeAddress'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmExtern class >> in: aStore native: aByteArray [
	"The bytes are those of a wasmtime_func_t, a wasmtime_memory_t or one of the others, which are the union in a wasmtime_extern_t. It has 24 bytes."

	^ self new
		  store: aStore native: aByteArray;
		  yourself
]

{ #category : 'instance creation' }
WasmExtern class >> in: aStore readFrom: anAddress [
	"What a wasmtime_extern_t of C holds. Its first byte is the kind."

	| kind |
	kind := anAddress uint8AtOffset: 0.
	kind = 4 ifTrue: [ WasmError signal: 'This binding does not support a memory that several threads share.' ].
	^ (self subclasses detect: [ :each | each kind = kind ]) in: aStore native: (anAddress copyFrom: ExternContent + 1 to: ExternSize)
]

{ #category : 'accessing' }
WasmExtern class >> kind [
	"The number of WASMTIME_EXTERN_FUNC and the others."

	^ self subclassResponsibility
]

{ #category : 'comparing' }
WasmExtern >> = anObject [
	"Two of the same thing in C are equal."

	^ self class = anObject class and: [ store == anObject store and: [ native = anObject native ] ]
]

{ #category : 'linking' }
WasmExtern >> as: anImport [
	"Wasmtime checks that my type is the one that the module asks for."

	^ self
]

{ #category : 'testing' }
WasmExtern >> checkStore: aStore [
	"Wasmtime ends the VM for some of what comes from another store, so this is known before."

	store == aStore ifFalse: [
			WasmWrongStoreError signal:
				('This {1} belongs to another store. What is used together must live in one store.' format: { self kindName }) ]
]

{ #category : 'linking' }
WasmExtern >> defineOn: aLinker at: aModuleName at: aName nativeType: aFunctionType in: aStore [

	| library |
	library := aStore library.
	self withNativeDo: [ :extern |
			library withCString: aModuleName do: [ :moduleName |
					library withCString: aName do: [ :name |
							library
								check: #wasmtime_linker_define
								with: {
										aLinker.
										aStore context.
										moduleName.
										aModuleName utf8Encoded size.
										name.
										aName utf8Encoded size.
										extern }
								orSignal: WasmLinkError ] ] ]
]

{ #category : 'comparing' }
WasmExtern >> hash [

	^ native hash
]

{ #category : 'accessing' }
WasmExtern >> kindName [

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmExtern >> native [

	^ native
]

{ #category : 'printing' }
WasmExtern >> printOn: aStream [

	super printOn: aStream.
	type ifNotNil: [ aStream nextPut: $(; print: type; nextPut: $) ]
]

{ #category : 'private' }
WasmExtern >> readType [

	^ self withNativeDo: [ :extern |
			  | address |
			  address := store library call: #wasmtime_extern_type with: {
					             store context.
					             extern }.
			  [ WasmExternType readExternType: address library: store library ] ensure: [
				  store library call: #wasm_externtype_delete with: { address } ] ]
]

{ #category : 'accessing' }
WasmExtern >> store [

	^ store
]

{ #category : 'initialization' }
WasmExtern >> store: aStore native: aByteArray [

	store := aStore.
	native := aByteArray.
	nativeAddress := native tfPointerAddress
]

{ #category : 'accessing' }
WasmExtern >> type [
	"My WasmExternType, which C tells me the first time."

	^ type ifNil: [ type := store evaluate: [ self readType ] ]
]

{ #category : 'private' }
WasmExtern >> withNativeDo: aBlock [
	"Give the block a wasmtime_extern_t."

	^ store library allocate: ExternSize during: [ :extern |
			  extern uint8AtOffset: 0 put: self class kind.
			  LibC memCopy: native to: extern + ExternContent size: native size.
			  aBlock value: extern ]
]
