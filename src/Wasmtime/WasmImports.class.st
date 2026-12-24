"
I hold what a module gets when it is instantiated. A module can touch nothing else.

Example:

	| module |
	module := WasmModule fromText: '(module
		(import ""env"" ""log"" (func $log (param i32)))
		(func (export ""run"") (call $log (i32.const 42))))'.
	(module instantiateWith: [ :imports |
		imports at: 'env' at: 'log' do: [ :number | Transcript show: number; cr ] ]) at: 'run'

A block takes the type that the module asks for. #at:at:put: takes what another instance of the same store exports: a function, a memory, a table, a global or a tag.

Instance variables:
- store: the WasmStore of the instance
- definitions: for each pair of names, what stands for it
"
Class {
	#name : 'WasmImports',
	#superclass : 'Object',
	#instVars : [
		'store',
		'definitions'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmImports class >> in: aStore [

	^ self new
		  store: aStore;
		  yourself
]

{ #category : 'accessing' }
WasmImports >> at: aModuleName at: aName do: aBlock [
	"Let the module call the block. It takes the type that the module asks for."

	self
		at: aModuleName
		at: aName
		type: nil
		do: aBlock
]

{ #category : 'accessing' }
WasmImports >> at: aModuleName at: aName put: anExtern [
	"Give the module something that another instance of the same store exports."

	anExtern checkStore: store.
	definitions at: aModuleName -> aName put: anExtern
]

{ #category : 'accessing' }
WasmImports >> at: aModuleName at: aName type: aTypeOrNil do: aBlock [
	"The module must ask for exactly this WasmFunctionType."

	definitions at: aModuleName -> aName put: (WasmHostFunction block: aBlock type: aTypeOrNil)
]

{ #category : 'accessing' }
WasmImports >> at: aModuleName putAll: anInstance [
	"Give the module all that an instance exports, under the same names."

	anInstance externsDo: [ :name :extern | self at: aModuleName at: name put: extern ]
]

{ #category : 'private' }
WasmImports >> checkMissing: aModule [

	| missing |
	missing := aModule imports reject: [ :each | definitions includesKey: each key ].
	missing ifNotEmpty: [
			WasmLinkError signal: ('The module needs what it was not given: {1}. Use #instantiateWith: to give it.' format:
					 { (', ' join: (missing collect: [ :each | each printString ])) }) ]
]

{ #category : 'private' }
WasmImports >> define: aModule on: aLinker [
	"A module can ask twice for the same."

	| defined |
	defined := Set new.
	aModule importsDo: [ :import :nativeType |
			(defined includes: import key) ifFalse: [
					defined add: import key.
					((definitions at: import key) as: import)
						defineOn: aLinker
						at: import moduleName
						at: import name
						nativeType: nativeType
						in: store ] ]
]

{ #category : 'initialization' }
WasmImports >> initialize [

	super initialize.
	definitions := Dictionary new
]

{ #category : 'instantiating' }
WasmImports >> instantiate: aModule [
	"The linker of C is made for this instance alone. It holds only what the module asks for."

	| linker |
	aModule engine == store engine ifFalse: [
		WasmWrongStoreError signal: 'The module was compiled by another engine than the one of this store.' ].
	self checkMissing: aModule.
	linker := WasmHandle new.
	store runtime
		keep: linker
		at: (store library call: #wasmtime_linker_new with: { store engine address })
		releasedBy: #wasmtime_linker_delete
		named: 'linker'
		for: self.
	^ [
		  self define: aModule on: linker address.
		  (WasmInstantiation of: aModule in: store linker: linker address) run ] ensure: [ linker release ]
]

{ #category : 'accessing' }
WasmImports >> store [
	"Where the instance will live. What I am given must live there too."

	^ store
]

{ #category : 'initialization' }
WasmImports >> store: aStore [

	store := aStore
]
