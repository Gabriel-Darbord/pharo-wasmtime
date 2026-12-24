"
I run a function of a module.

Example:

	| instance |
	instance := (WasmModule fromText: '(module (func (export ""one"") (result i32) i32.const 1))') instantiate.
	(WasmFunctionCall function: (instance at: 'one') arguments: #(  )) run ""1""

Instance variables:
- function: the WasmFunction
- arguments: the objects of Pharo that it gets
- type: its WasmFunctionType
- results: the objects that it answered, in an array
"
Class {
	#name : 'WasmFunctionCall',
	#superclass : 'WasmCall',
	#instVars : [
		'function',
		'arguments',
		'results',
		'type'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmFunctionCall class >> function: aFunction arguments: aCollection [

	^ self new
		  store: aFunction store;
		  function: aFunction arguments: aCollection;
		  yourself
]

{ #category : 'private' }
WasmFunctionCall >> argumentOffset [

	^ 16 + FunctionSize
]

{ #category : 'initialization' }
WasmFunctionCall >> function: aFunction arguments: aCollection [
	"The type is asked for here, because C cannot tell it once I begin."

	function := aFunction.
	type := function type.
	arguments := aCollection
]

{ #category : 'private' }
WasmFunctionCall >> readResult [

	results := [
		           type
			           read: type results size
			           valuesAt: future buffer
			           offset: self resultOffset
			           in: store ] ensure: [ type releaseResultsAt: future buffer offset: self resultOffset library: store library ]
]

{ #category : 'private' }
WasmFunctionCall >> result [
	"Nil for no result, the value for one, an array for several."

	results ifEmpty: [ ^ nil ].
	^ results size = 1
		  ifTrue: [ results first ]
		  ifFalse: [ results ]
]

{ #category : 'private' }
WasmFunctionCall >> resultOffset [

	^ type parameters size * ValueSize + self argumentOffset
]

{ #category : 'private' }
WasmFunctionCall >> start [
	"The memory holds the two addresses of the future in 16 bytes, then the function, each argument and each result."

	| buffer library argumentCount |
	library := store library.
	argumentCount := type parameters size.
	buffer := self newFutureOfSize: argumentCount + type results size * ValueSize + FunctionSize.
	function writeNativeTo: buffer offset: 16.
	[
		type
			writeArguments: arguments
			to: buffer
			offset: self argumentOffset
			in: store.
		future address: (library call: #wasmtime_func_call_async with: {
					 store context.
					 (buffer + 16).
					 (buffer + self argumentOffset).
					 argumentCount.
					 (buffer + self resultOffset).
					 type results size.
					 buffer.
					 (buffer + 8) }) ] ensure: [ type releaseArgumentsAt: buffer offset: self argumentOffset library: library ]
]
