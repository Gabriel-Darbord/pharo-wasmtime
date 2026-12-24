"
I run a function for the test suite. I take and answer floats as integers with the same bits, and I answer the results in an array, also when there is one or none.

Example:

	| instance |
	instance := (WasmModule fromText: '(module (func (export ""one"") (result f32) f32.const 1))') instantiate.
	(WasmScriptCall function: (instance at: 'one') arguments: #(  )) run ""#(1065353216)""
"
Class {
	#name : 'WasmScriptCall',
	#superclass : 'WasmFunctionCall',
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'initialization' }
WasmScriptCall >> function: aFunction arguments: aCollection [

	super function: aFunction arguments: aCollection.
	type := WasmScriptFunctionType of: type
]

{ #category : 'private' }
WasmScriptCall >> result [

	^ results
]
