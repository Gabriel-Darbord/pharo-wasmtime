"
I am a component of WebAssembly, checked and compiled for this computer: one or more modules, with a description in WIT of what they need and what they offer. My functions take and answer texts, lists, records and resources, and not only numbers as those of a WasmModule. I hold code and no state: make an instance to run it.

Example:

	| component |
	component := WasmComponent fromText: '(component
		(import ""greet"" (func $greet (param ""name"" string) (result string)))
		(export ""welcome"" (func $greet)))'.
	component wit.
	((component instantiateWith: [ :given |
		given at: 'greet' do: [ :name | 'Hello ' , name ] ]) at: 'welcome') value: 'Pharo' ""'Hello Pharo'""

My superclass says how I am read, and how the result of the compilation is kept.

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

{ #category : 'printing' }
WasmComponent >> printItems: someItems as: aWord on: aStream [

	someItems keysAndValuesDo: [ :name :item |
			| text |
			text := String streamContents: [ :stream |
					        stream << aWord << ' '.
					        item printDeclarationOf: name on: stream ].
			text linesDo: [ :line |
					aStream
						cr;
						tab;
						<< line ] ]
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
	exports := items last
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
			  self printItems: imports as: 'import' on: stream.
			  self printItems: exports as: 'export' on: stream.
			  stream
				  cr;
				  nextPut: $} ]
]
