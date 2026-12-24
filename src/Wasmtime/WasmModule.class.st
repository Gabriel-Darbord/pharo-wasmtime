"
I am a module of WebAssembly, checked and compiled for this computer. I hold code and no state: make an instance to run it, as many as you want.

	| module |
	module := WasmModule fromText: '(module (func (export ""add"") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add))'.
	module exports.
	(module instantiate at: 'add') value: 40 value: 2 ""42""

A module speaks in numbers, and shares its memory for the rest. A WasmComponent speaks in texts, records and lists. My superclass says how both are read, and how the result of the compilation is kept.

Instance variables:
- imports: what I need, an array of WasmImport
- exports: what I give, an array of WasmExport
"
Class {
	#name : 'WasmModule',
	#superclass : 'WasmCode',
	#instVars : [
		'imports',
		'exports'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'private' }
WasmModule class >> functionToCompile [

	^ #wasmtime_module_new
]

{ #category : 'private' }
WasmModule class >> functionToReadCompiled [

	^ #wasmtime_module_deserialize
]

{ #category : 'testing' }
WasmModule class >> isForComponents [

	^ false
]

{ #category : 'private' }
WasmModule class >> refuseOther [

	WasmModuleError signal: 'This is a component of WebAssembly, and not a module. Read it with WasmComponent.'
]

{ #category : 'testing' }
WasmModule class >> validate: aByteArray [
	"Check a module without compiling it. Signal a WasmModuleError when something is wrong."

	| engine |
	(self isComponent: aByteArray) ifTrue: [ self refuseOther ].
	engine := WasmEngine default.
	engine library withBytes: aByteArray do: [ :bytes |
			engine library
				check: #wasmtime_module_validate
				with: {
						engine address.
						bytes.
						aByteArray size }
				orSignal: WasmModuleError ]
]

{ #category : 'accessing' }
WasmModule >> exportNamed: aString [

	^ exports detect: [ :each | each name = aString ]
]

{ #category : 'accessing' }
WasmModule >> exports [
	"What I give, an array of WasmExport in the order of the module."

	^ exports
]

{ #category : 'private' }
WasmModule >> functionToRelease [

	^ #wasmtime_module_delete
]

{ #category : 'private' }
WasmModule >> functionToSave [

	^ #wasmtime_module_serialize
]

{ #category : 'accessing' }
WasmModule >> imports [
	"What I need, an array of WasmImport in the order of the module."

	^ imports
]

{ #category : 'private' }
WasmModule >> importsDo: aBlock [
	"Give the block each WasmImport with its wasm_externtype_t of C, which is gone afterwards."

	self withVectorFrom: #wasmtime_module_imports releasedBy: #wasm_importtype_vec_delete do: [ :addresses |
			addresses do: [ :address |
					| type |
					type := self library call: #wasm_importtype_type with: { address }.
					aBlock
						value: (WasmImport
								 moduleName: (self nameFrom: #wasm_importtype_module of: address)
								 name: (self nameFrom: #wasm_importtype_name of: address)
								 type: (WasmExternType readExternType: type library: self library))
						value: type ] ]
]

{ #category : 'inspecting' }
WasmModule >> inspectionExports: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Exports'>
	^ aBuilder newTable
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :each | each name ]);
		  addColumn: (SpStringTableColumn title: 'Kind' evaluated: [ :each | each type kindName ]);
		  addColumn: (SpStringTableColumn title: 'Type' evaluated: [ :each | each type printString ]);
		  items: exports;
		  yourself
]

{ #category : 'inspecting' }
WasmModule >> inspectionImports: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Imports'>
	^ aBuilder newTable
		  addColumn: (SpStringTableColumn title: 'Module' evaluated: [ :each | each moduleName ]);
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :each | each name ]);
		  addColumn: (SpStringTableColumn title: 'Kind' evaluated: [ :each | each type kindName ]);
		  addColumn: (SpStringTableColumn title: 'Type' evaluated: [ :each | each type printString ]);
		  items: imports;
		  yourself
]

{ #category : 'inspecting' }
WasmModule >> inspectionImportsContext: aContext [

	aContext active: imports isNotEmpty
]

{ #category : 'instantiating' }
WasmModule >> instantiate [
	"A new instance in a store of its own, with the limits of a new WasmStore. It gets nothing: a WasmLinkError says what is missing when I need something."

	^ self instantiateIn: (WasmStore on: engine)
]

{ #category : 'instantiating' }
WasmModule >> instantiateIn: aStore [

	^ self instantiateIn: aStore with: [ :none |  ]
]

{ #category : 'instantiating' }
WasmModule >> instantiateIn: aStore with: aBlock [

	| given |
	given := WasmImports in: aStore.
	aBlock value: given.
	^ given instantiate: self
]

{ #category : 'instantiating' }
WasmModule >> instantiateWith: aBlock [
	"A new instance in a store of its own. The block gets the WasmImports, and says there what I get."

	^ self instantiateIn: (WasmStore on: engine) with: aBlock
]

{ #category : 'accessing' }
WasmModule >> kindName [

	^ 'module'
]

{ #category : 'private' }
WasmModule >> nameFrom: aName of: anAddress [

	^ self library stringOfVector: (self library call: aName with: { anAddress })
]

{ #category : 'printing' }
WasmModule >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << imports size asString << ' imports, ' << exports size asString << ' exports)'
]

{ #category : 'initialization' }
WasmModule >> readExports [

	exports := self withVectorFrom: #wasmtime_module_exports releasedBy: #wasm_exporttype_vec_delete do: [ :addresses |
			           addresses collect: [ :address |
					           WasmExport
						           name: (self nameFrom: #wasm_exporttype_name of: address)
						           type:
						           (WasmExternType
							            readExternType: (self library call: #wasm_exporttype_type with: { address })
							            library: self library) ] ]
]

{ #category : 'initialization' }
WasmModule >> readImports [

	imports := OrderedCollection new.
	self importsDo: [ :import :native | imports add: import ].
	imports := imports asArray
]

{ #category : 'initialization' }
WasmModule >> readTypes [

	self
		readImports;
		readExports
]

{ #category : 'running' }
WasmModule >> run: aProgram [
	"Run me as a WASI program, from its beginning to its end. The WasmProgram says what I get. Answer the WasmProgramRun, with what I wrote and the status that I ended with. A WasmTrap is signalled as always."

	^ self run: aProgram in: (WasmStore on: engine)
]

{ #category : 'running' }
WasmModule >> run: aProgram in: aStore [
	"The store gives the limits. It must be a new one: a program runs once in a store."

	| given run |
	given := WasmImports in: aStore.
	run := given addProgram: aProgram.
	run runDuring: [
			((given instantiate: self)
				 at: '_start'
				 ifAbsent: [ WasmArgumentError signal: 'This module is no WASI program: it exports no function _start.' ]) value ].
	^ run
]

{ #category : 'private' }
WasmModule >> withVectorFrom: aName releasedBy: aReleaser do: aBlock [

	^ self library allocate: VectorSize during: [ :vector |
			  self library call: aName with: {
					  self address.
					  vector }.
			  [ aBlock value: (self library addressesOfVector: vector) ] ensure: [ self library call: aReleaser with: { vector } ] ]
]
