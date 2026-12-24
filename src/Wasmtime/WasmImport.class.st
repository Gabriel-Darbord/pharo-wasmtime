"
I describe something that a module needs. It has two names: the one of a module that it expects it from, which can be any word, and its own.

Example:

	(WasmModule fromText: '(module (import ""env"" ""log"" (func (param i32))))') imports first

Instance variables:
- moduleName: the first of the two names
"
Class {
	#name : 'WasmImport',
	#superclass : 'WasmExport',
	#instVars : [
		'moduleName'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'instance creation' }
WasmImport class >> moduleName: aModuleName name: aString type: aType [

	^ (self name: aString type: aType)
		  moduleName: aModuleName;
		  yourself
]

{ #category : 'accessing' }
WasmImport >> fullName [

	^ '{1}.{2}' format: {
			  moduleName.
			  name }
]

{ #category : 'accessing' }
WasmImport >> key [
	"What tells me from the other imports."

	^ moduleName -> name
]

{ #category : 'accessing' }
WasmImport >> moduleName [

	^ moduleName
]

{ #category : 'initialization' }
WasmImport >> moduleName: aString [

	moduleName := aString
]
