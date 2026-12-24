"
I am a module that is ready to run, with its own memories, tables and globals. I answer what the module exports by its name.

Example:

	| instance |
	instance := (WasmModule fromText: '(module
		(memory (export ""data"") 1)
		(func (export ""add"") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add))') instantiate.
	(instance at: 'add') value: 40 value: 2. ""42""
	(instance at: 'data') byteSize ""65536""

Instance variables:
- store: the WasmStore that I live in
- module: the WasmModule that I was made from
- native: the 16 bytes of the wasmtime_instance_t
- nativeAddress: where these bytes are in memory. They do not move.
- externs: what was asked for already, by its name
"
Class {
	#name : 'WasmInstance',
	#superclass : 'Object',
	#instVars : [
		'store',
		'module',
		'native',
		'externs',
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
WasmInstance class >> in: aStore module: aModule native: aByteArray [

	^ self new
		  store: aStore module: aModule native: aByteArray;
		  yourself
]

{ #category : 'accessing' }
WasmInstance >> at: aName [
	"What I export under this name: a WasmFunction, a WasmMemory, a WasmTable, a WasmGlobal or a WasmTag."

	^ self at: aName ifAbsent: [
			  WasmArgumentError signal: ('This module exports nothing named {1}. It exports: {2}.' format: {
						   aName.
						   (', ' join: self names) }) ]
]

{ #category : 'accessing' }
WasmInstance >> at: aName ifAbsent: aBlock [

	^ externs at: aName ifAbsent: [ (self findExtern: aName) ifNil: aBlock ifNotNil: [ :extern | externs at: aName put: extern ] ]
]

{ #category : 'enumerating' }
WasmInstance >> externsDo: aBlock [
	"Give the block each name, and what I export under it."

	self names do: [ :name | aBlock value: name value: (self at: name) ]
]

{ #category : 'private' }
WasmInstance >> findExtern: aName [

	^ store evaluate: [
			  store library withCString: aName do: [ :name |
					  store library allocate: ExternSize during: [ :extern |
							  (store library test: #wasmtime_instance_export_get with: {
									   store context.
									   nativeAddress.
									   name.
									   aName utf8Encoded size.
									   extern }) ifTrue: [ WasmExtern in: store readFrom: extern ] ] ] ]
]

{ #category : 'inspecting' }
WasmInstance >> inspectedExterns [
	"What I export, by name. Nothing while another process uses my store: the inspector must not wait."

	^ store evaluate: [ self names collect: [ :name | name -> (self at: name) ] ] ifBusy: [ #(  ) ]
]

{ #category : 'inspecting' }
WasmInstance >> inspectionExports: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Exports'>
	^ aBuilder newTable
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :each | each key ]);
		  addColumn: (SpStringTableColumn title: 'Kind' evaluated: [ :each | each value kindName ]);
		  addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :each | each value printString ]);
		  items: (self inspectedExterns collect: [ :each | StInspectorAssociationNode hostObject: each ]);
		  yourself
]

{ #category : 'accessing' }
WasmInstance >> module [

	^ module
]

{ #category : 'accessing' }
WasmInstance >> names [
	"The names of what I export, in the order of the module."

	^ module exports collect: [ :each | each name ]
]

{ #category : 'printing' }
WasmInstance >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << (', ' join: self names) << ')'
]

{ #category : 'accessing' }
WasmInstance >> store [

	^ store
]

{ #category : 'initialization' }
WasmInstance >> store: aStore module: aModule native: aByteArray [

	store := aStore.
	module := aModule.
	native := aByteArray.
	nativeAddress := native tfPointerAddress.
	externs := Dictionary new
]
