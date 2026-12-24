"
A function of a component answered that something went wrong. This is an answer like another one: the component goes on, and I hold the value that it gave.

Example:

	| instance |
	instance := (WasmComponent fromText: '(component
		(import ""read"" (func $read (result (result string (error string)))))
		(export ""load"" (func $read)))') instantiateWith: [ :given | given at: 'read' do: [ WasmResult failedWith: 'no such file' ] ].
	[ (instance at: 'load') value ]
		on: WasmResultError
		do: [ :error | error value ] ""'no such file'""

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
