"
I am the type of a tag, which tells one kind of exception of a module from the others.

Example:

	(WasmModule fromText: '(module (tag (export ""failure"") (param i32)))') exports first type parameters

Instance variables:
- function: the WasmFunctionType whose parameters are the values that such an exception carries
"
Class {
	#name : 'WasmTagType',
	#superclass : 'WasmExternType',
	#instVars : [
		'function'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'private' }
WasmTagType class >> castName [

	^ #wasm_externtype_as_tagtype_const
]

{ #category : 'accessing' }
WasmTagType >> function [

	^ function
]

{ #category : 'accessing' }
WasmTagType >> kindName [

	^ 'tag'
]

{ #category : 'accessing' }
WasmTagType >> parameters [

	^ function parameters
]

{ #category : 'printing' }
WasmTagType >> printOn: aStream [

	aStream << '(' << (' ' join: (self parameters collect: [ :each | each name ])) << ')'
]

{ #category : 'reading' }
WasmTagType >> readFrom: anAddress library: aLibrary [

	function := WasmFunctionType readFrom: (aLibrary call: #wasm_tagtype_functype with: { anAddress }) library: aLibrary
]
