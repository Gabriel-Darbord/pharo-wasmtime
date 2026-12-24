"
I find the modules that a component exports as they are. The scripts of the test suite give such a module to other components, and the C API of Wasmtime cannot take it from an instance.

Example:

	(WasmScriptModules in: (WasmComponent bytesFromText: '(component (core module (export ""empty"")))')) keys ""#('empty')""

I only find a module that is written in the component itself.

Instance variables:
- modules: the bytes of each module, by its index
- found: the bytes of each module that is exported, by name
"
Class {
	#name : 'WasmScriptModules',
	#superclass : 'WasmComponentBinary',
	#instVars : [
		'modules',
		'found'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'reading' }
WasmScriptModules class >> in: aByteArray [
	"The bytes of each exported module, by name."

	^ self new
		  bytes: aByteArray;
		  find
]

{ #category : 'reading' }
WasmScriptModules >> find [

	modules := Dictionary new.
	found := Dictionary new.
	self readSections.
	^ found
]

{ #category : 'reading' }
WasmScriptModules >> readExport [

	| original name |
	original := super readExport.
	original key = #module ifFalse: [ ^ original ].
	modules at: original value ifPresent: [ :module |
			name := exports keyAtValue: #module -> ((counts at: #module) - 1).
			found at: name put: module.
			modules at: (counts at: #module) - 1 put: module ].
	^ original
]

{ #category : 'reading' }
WasmScriptModules >> readSection: aNumber size: aSize [
	"The section 1 is a whole module."

	aNumber = 1 ifFalse: [ ^ super readSection: aNumber size: aSize ].
	modules at: (self count: #module times: 1) put: (bytes copyFrom: position to: position + aSize - 1)
]
