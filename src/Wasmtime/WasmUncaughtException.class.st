"
A module threw an exception of WebAssembly, with the instruction throw, and did not catch it.

Example:

	| instance |
	instance := (WasmModule fromText: '(module (tag $e (param i32)) (func (export ""f"") (throw $e (i32.const 7))))') instantiate.
	[ (instance at: 'f') value ]
		on: WasmUncaughtException
		do: [ :error | error values ] ""#(7)""

Instance variables:
- reference: the exception, as a value that can be given back to a module of the same store
- values: what the module threw with it
"
Class {
	#name : 'WasmUncaughtException',
	#superclass : 'WasmError',
	#instVars : [
		'reference',
		'values'
	],
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}

{ #category : 'accessing' }
WasmUncaughtException >> reference [

	^ reference
]

{ #category : 'initialization' }
WasmUncaughtException >> reference: aReference values: aCollection [

	reference := aReference.
	values := aCollection.
	self messageText:
		('The module threw an exception with the values {1}, and did not catch it.' format: { aCollection printString })
]

{ #category : 'accessing' }
WasmUncaughtException >> values [

	^ values
]
