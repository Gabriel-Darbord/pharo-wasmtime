"
I am a component of WebAssembly, checked and compiled for this computer: one or more modules, with a description in WIT of what they need and what they offer. My functions take and answer texts, lists, records and resources, and not only numbers as those of a WasmModule. I hold code and no state: make an instance to run it.

Example:

	| component instance |
	component := WasmComponent fromText: '(component
		(core module $code
			(memory (export ""memory"") 1)
			(data (i32.const 0) ""\08\00\00\00\05\00\00\00Hello"")
			(func (export ""hello"") (result i32) i32.const 0))
		(core instance $code (instantiate $code))
		(func (export ""hello"") (result string)
			(canon lift (core func $code ""hello"") (memory (core memory $code ""memory"")))))'.
	component wit.
	instance := component instantiate.
	(instance at: 'hello') value ""'Hello'""

A component that needs functions gets them with #instantiateWith:, see WasmComponentImports. My superclass says how I am read, and how the result of the compilation is kept.

Instance variables:
- imports: what I need, an OrderedDictionary of WasmWitItem by name
- exports: what I give, the same
"
Class {
	#name : 'WasmComponent',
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

{ #category : 'instance creation' }
WasmComponent class >> fromBytes: aByteArray engine: anEngine [
	"C cannot drop a resource of the component from outside. So a component that exports some gets a function for each of them, and is compiled again: see WasmComponentBinary."

	| component paths |
	component := super fromBytes: aByteArray engine: anEngine.
	paths := component pathsOfResources.
	paths ifEmpty: [ ^ component ].
	component close.
	^ super fromBytes: (WasmComponentBinary addDropsTo: aByteArray for: paths) engine: anEngine
]

{ #category : 'instance creation' }
WasmComponent class >> fromCompiledBytes: aByteArray engine: anEngine [

	| component |
	component := super fromCompiledBytes: aByteArray engine: anEngine.
	component pathsWithoutDrop ifNotEmpty: [
			WasmModuleError signal:
				'This component was compiled by another tool, and nothing in it drops its resources. Read the original with #fromFile:, and keep the result with #saveCompiledTo:.' ].
	^ component
]

{ #category : 'private' }
WasmComponent class >> functionToCompile [

	^ #wasmtime_component_new
]

{ #category : 'private' }
WasmComponent class >> functionToReadCompiled [

	^ #wasmtime_component_deserialize
]

{ #category : 'testing' }
WasmComponent class >> isForComponents [

	^ true
]

{ #category : 'private' }
WasmComponent class >> refuseOther [

	WasmModuleError signal: 'This is a module of WebAssembly, and not a component. Read it with WasmModule.'
]

{ #category : 'private' }
WasmComponent >> collectResourcesIn: someItems path: someNames that: aBlock to: aDictionary [

	someItems keysAndValuesDo: [ :name :item |
			| path |
			path := someNames copyWith: name.
			(item isResource and: [ aBlock value: item ]) ifTrue: [ aDictionary at: item ifAbsentPut: [ path ] ].
			self
				collectResourcesIn: item items
				path: path
				that: aBlock
				to: aDictionary ]
]

{ #category : 'accessing' }
WasmComponent >> exports [
	"What I give, in my order: an OrderedDictionary of WasmWitItem by name."

	^ exports
]

{ #category : 'private' }
WasmComponent >> functionToRelease [

	^ #wasmtime_component_delete
]

{ #category : 'private' }
WasmComponent >> functionToSave [

	^ #wasmtime_component_serialize
]

{ #category : 'accessing' }
WasmComponent >> imports [
	"What I need, in my order: an OrderedDictionary of WasmWitItem by name."

	^ imports
]

{ #category : 'instantiating' }
WasmComponent >> importsIn: aStore [

	^ WasmComponentImports in: aStore
]

{ #category : 'inspecting' }
WasmComponent >> inspectionExports: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Exports'>
	^ self treeOf: exports on: aBuilder
]

{ #category : 'inspecting' }
WasmComponent >> inspectionImports: aBuilder [

	<inspectorPresentationOrder: 2 title: 'Imports'>
	^ self treeOf: imports on: aBuilder
]

{ #category : 'inspecting' }
WasmComponent >> inspectionImportsContext: aContext [

	aContext active: imports isNotEmpty
]

{ #category : 'inspecting' }
WasmComponent >> inspectionWit: aBuilder [

	<inspectorPresentationOrder: 0 title: 'WIT'>
	^ aBuilder newText
		  text: self wit;
		  beNotEditable;
		  yourself
]

{ #category : 'accessing' }
WasmComponent >> kindName [

	^ 'component'
]

{ #category : 'private' }
WasmComponent >> pathsOfResources [
	"The names that lead to each resource that I have."

	^ self pathsOfResourcesThat: [ :resource | resource isGiven not ]
]

{ #category : 'private' }
WasmComponent >> pathsOfResourcesThat: aBlock [

	| found |
	found := OrderedDictionary new.
	self
		collectResourcesIn: exports
		path: #(  )
		that: aBlock
		to: found.
	^ found values
]

{ #category : 'private' }
WasmComponent >> pathsWithoutDrop [
	"The names that lead to each resource of mine that nothing can drop yet."

	^ self pathsOfResourcesThat: [ :resource | resource needsDrop ]
]

{ #category : 'printing' }
WasmComponent >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << imports size asString << ' imports, ' << exports size asString << ' exports)'
]

{ #category : 'initialization' }
WasmComponent >> readTypes [

	| items |
	items := WasmWitReader read: self.
	imports := items first.
	exports := items last.
	self takeDrops
]

{ #category : 'running' }
WasmComponent >> run: aProgram [
	"Run me as a WASI program, from its beginning to its end. The WasmProgram says what I get. Answer the WasmProgramRun, with what I wrote and the status that I ended with. A WasmTrap is signalled as always."

	^ self run: aProgram in: (WasmStore on: engine)
]

{ #category : 'running' }
WasmComponent >> run: aProgram in: aStore [
	"The store gives the limits. It must be a new one: a program runs once in a store."

	| given run |
	given := WasmComponentImports in: aStore.
	run := given addProgram: aProgram.
	[
		run runDuring: [
				(((given instantiate: self)
					  at: 'wasi:cli/run'
					  ifAbsent: [ WasmArgumentError signal: 'This component is no WASI program: it exports no wasi:cli/run.' ]) at: 'run') value ] ]
		ensure: [ run close ].
	^ run
]

{ #category : 'private' }
WasmComponent >> takeDrop: anItem named: aName [
	"Answer whether the item is a function that was added for a resource."

	| resource |
	resource := anItem droppedResource ifNil: [ ^ false ].
	resource needsDrop ifFalse: [ ^ false ].
	resource dropName: aName.
	^ true
]

{ #category : 'private' }
WasmComponent >> takeDrops [
	"The functions that WasmComponentBinary added are no part of what I offer. Each resource knows its own. They come last, so a function of the component itself stays, even with such a name."

	exports associations reverseDo: [ :each |
			((each key beginsWith: WasmComponentBinary dropPrefix) and: [ self takeDrop: each value named: each key ]) ifTrue: [
				exports removeKey: each key ] ]
]

{ #category : 'inspecting' }
WasmComponent >> treeOf: someItems on: aBuilder [
	"An interface opens to what it holds."

	^ aBuilder newTreeTable
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :each | each key ]);
		  addColumn: (SpStringTableColumn title: 'Kind' evaluated: [ :each | each value kindName ]);
		  addColumn: (SpStringTableColumn title: 'Type' evaluated: [ :each | each value summary ]);
		  children: [ :each | each value items associations ];
		  roots: someItems associations;
		  yourself
]

{ #category : 'printing' }
WasmComponent >> wit [
	"What I need and what I give, written as a world of WIT."

	^ String streamContents: [ :stream |
			  stream << 'world component {'.
			  WasmWitItem
				  printDeclarationsOf: imports as: 'import ' on: stream;
				  printDeclarationsOf: exports as: 'export ' on: stream.
			  stream
				  cr;
				  nextPut: $} ]
]
