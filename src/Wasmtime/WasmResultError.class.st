"
A function of a component answered that something went wrong. This is an answer like another one: the component goes on, and I hold the value that it gave.

Example:

	| instance |
	instance := (WasmComponent fromText: '(component
		(core module $code
			(memory (export ""memory"") 1)
			(data (i32.const 0) ""\01\07"")
			(func (export ""read"") (result i32) i32.const 0))
		(core instance $code (instantiate $code))
		(func (export ""read"") (result (result string (error u8)))
			(canon lift (core func $code ""read"") (memory (core memory $code ""memory"")))))') instantiate.
	[ (instance at: 'read') value ]
		on: WasmResultError
		do: [ :error | error value ] ""7""

Instance variables:
- value: what the function said about the error, or nil
"
Class {
	#name : 'WasmResultError',
	#superclass : 'WasmError',
	#instVars : [
		'value'
	],
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}

{ #category : 'signalling' }
WasmResultError class >> signalValue: anObject [

	^ self new
		  value: anObject;
		  signal
]

{ #category : 'accessing' }
WasmResultError >> messageText [

	^ value
		  ifNil: [ 'The function answered an error without a value.' ]
		  ifNotNil: [ 'The function answered an error: {1}' format: { (value printString truncateWithElipsisTo: 200) } ]
]

{ #category : 'accessing' }
WasmResultError >> value [

	^ value
]

{ #category : 'initialization' }
WasmResultError >> value: anObject [

	value := anObject
]
