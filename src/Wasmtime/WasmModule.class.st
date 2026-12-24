"
I am a module of WebAssembly, checked and compiled for this computer. I hold code and no state: make an instance to run it, as many as you want.

Examples:

	| module |
	module := WasmModule fromText: '(module (func (export ""add"") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add))'.
	module exports.
	(module instantiate at: 'add') value: 40 value: 2 ""42""

To compile takes time for a large module, and the image waits. Do it once and keep the result:

	| file |
	file := FileLocator temp / 'empty.cwasm'.
	(WasmModule fromText: '(module)') saveCompiledTo: file.
	WasmModule fromCompiledFile: file

Read only compiled files that you made yourself. They hold code of the processor, and nothing checks what it does.

My memory of C is freed when I am garbage collected, or with #close. After the image is started again, I signal a WasmClosedError.

Instance variables:
- engine: the WasmEngine that compiled me
- handle: the wasmtime_module_t of C
- imports: what I need, an array of WasmImport
- exports: what I give, an array of WasmExport
"
Class {
	#name : 'WasmModule',
	#superclass : 'Object',
	#instVars : [
		'engine',
		'handle',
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

{ #category : 'converting' }
WasmModule class >> bytesFromEncodedText: aByteArray library: aLibrary [
	"The same, for a text in UTF-8. Wasmtime checks the encoding."

	^ aLibrary withBytes: aByteArray do: [ :text |
			  aLibrary takeBytesFrom: [ :result |
					  aLibrary
						  check: #wasmtime_wat2wasm
						  with: {
								  text.
								  aByteArray size.
								  result }
						  orSignal: WasmModuleError ] ]
]

{ #category : 'converting' }
WasmModule class >> bytesFromText: aString [
	"Translate a module from its text form to its binary form."

	^ self bytesFromEncodedText: aString utf8Encoded library: WasmRuntime current library
]

{ #category : 'instance creation' }
WasmModule class >> fromBytes: aByteArray [
	"A module in the binary form of WebAssembly. A WasmModuleError says what is wrong with it."

	^ self fromBytes: aByteArray engine: WasmEngine default
]

{ #category : 'instance creation' }
WasmModule class >> fromBytes: aByteArray engine: anEngine [

	| address |
	address := anEngine library withBytes: aByteArray do: [ :bytes |
			           anEngine library allocate: 8 during: [ :result |
					           anEngine library
						           check: #wasmtime_module_new
						           with: {
								           anEngine address.
								           bytes.
								           aByteArray size.
								           result }
						           orSignal: WasmModuleError.
					           result pointerAtOffset: 0 ] ].
	^ self on: address engine: anEngine
]

{ #category : 'instance creation' }
WasmModule class >> fromCompiledBytes: aByteArray engine: anEngine [
	"The same rule holds as for #fromCompiledFile:."

	| address |
	address := anEngine library withBytes: aByteArray do: [ :bytes |
			           anEngine library allocate: 8 during: [ :result |
					           anEngine library
						           check: #wasmtime_module_deserialize
						           with: {
								           anEngine address.
								           bytes.
								           aByteArray size.
								           result }
						           orSignal: WasmModuleError.
					           result pointerAtOffset: 0 ] ].
	^ self on: address engine: anEngine
]

{ #category : 'instance creation' }
WasmModule class >> fromCompiledFile: aFile [
	"What #saveCompiledTo: wrote. Give me only files that you trust: they hold code of the processor, and nothing checks what it does.
	A file of another version of Wasmtime, or for another processor, is refused with a WasmModuleError."

	^ self fromCompiledBytes: (aFile asFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) engine: WasmEngine default
]

{ #category : 'instance creation' }
WasmModule class >> fromFile: aFile [
	"A module in its binary form, or in its text form."

	^ self fromFile: aFile engine: WasmEngine default
]

{ #category : 'instance creation' }
WasmModule class >> fromFile: aFile engine: anEngine [

	| bytes |
	bytes := aFile asFileReference binaryReadStreamDo: [ :stream | stream upToEnd ].
	(self isBinary: bytes) ifFalse: [ bytes := self bytesFromEncodedText: bytes library: anEngine library ].
	^ self fromBytes: bytes engine: anEngine
]

{ #category : 'instance creation' }
WasmModule class >> fromText: aString [
	"A module in the text form of WebAssembly."

	^ self fromBytes: (self bytesFromText: aString)
]

{ #category : 'instance creation' }
WasmModule class >> fromText: aString engine: anEngine [

	^ self fromBytes: (self bytesFromEncodedText: aString utf8Encoded library: anEngine library) engine: anEngine
]

{ #category : 'testing' }
WasmModule class >> isBinary: aByteArray [

	^ aByteArray beginsWith: #[ 0 97 115 109 ]
]

{ #category : 'private' }
WasmModule class >> on: anAddress engine: anEngine [

	^ self new
		  address: anAddress engine: anEngine;
		  yourself
]

{ #category : 'testing' }
WasmModule class >> validate: aByteArray [
	"Check a module without compiling it. Signal a WasmModuleError when something is wrong."

	| engine |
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
WasmModule >> address [

	^ handle address
]

{ #category : 'initialization' }
WasmModule >> address: anAddress engine: anEngine [

	engine := anEngine.
	handle := engine runtime
		          own: anAddress
		          releasedBy: #wasmtime_module_delete
		          named: 'module'
		          for: self.
	self readImports.
	self readExports
]

{ #category : 'releasing' }
WasmModule >> close [
	"Free my memory of C now. My instances go on."

	handle release
]

{ #category : 'saving' }
WasmModule >> compiledBytes [
	"The code of the processor that I was compiled to. See WasmModule class>>#fromCompiledFile:."

	^ self library takeBytesFrom: [ :vector |
			  self library
				  check: #wasmtime_module_serialize
				  with: {
						  self address.
						  vector }
				  orSignal: WasmModuleError ]
]

{ #category : 'accessing' }
WasmModule >> engine [

	^ engine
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

{ #category : 'testing' }
WasmModule >> isOpen [

	^ handle isOpen
]

{ #category : 'private' }
WasmModule >> library [

	^ engine library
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

{ #category : 'compiled code' }
WasmModule >> saveCompiledTo: aFile [
	"Keep what the compilation gave. WasmModule class>>#fromCompiledFile: reads it in a moment. The file takes its name when it is whole, because half of it must never be run."

	| file part |
	file := aFile asFileReference.
	part := file parent / (file basename , '.part').
	part ensureDelete.
	part binaryWriteStreamDo: [ :stream | stream nextPutAll: self compiledBytes ].
	file ensureDelete.
	part moveTo: file
]

{ #category : 'private' }
WasmModule >> withVectorFrom: aName releasedBy: aReleaser do: aBlock [

	^ self library allocate: VectorSize during: [ :vector |
			  self library call: aName with: {
					  self address.
					  vector }.
			  [ aBlock value: (self library addressesOfVector: vector) ] ensure: [ self library call: aReleaser with: { vector } ] ]
]
