"
I am one call of a function of a component.

The process of the caller writes the arguments before the call begins, and reads the answer after its end, because a long list takes time. Only #start and #release use the store.

Example, as a WasmComponentFunction does it:

	| instance |
	instance := (WasmComponent fromText: '(component
		(core module $code (func (export ""next"") (param i32) (result i32) (i32.add (local.get 0) (i32.const 1))))
		(core instance $code (instantiate $code))
		(func (export ""next"") (param ""number"" u32) (result u32) (canon lift (core func $code ""next""))))') instantiate.
	(WasmComponentFunctionCall function: (instance at: 'next') arguments: #( 41 )) run ""42""

Instance variables:
- function: the WasmComponentFunction
- arguments: the objects of the caller
- answer: the value of the function, before a result of WIT is looked into
- transfer: the WasmValueTransfer that writes and reads the values
"
Class {
	#name : 'WasmComponentFunctionCall',
	#superclass : 'WasmComponentCall',
	#instVars : [
		'function',
		'arguments',
		'answer',
		'transfer'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentFunctionCall class >> function: aFunction arguments: aCollection [

	^ self new
		  store: aFunction store;
		  function: aFunction arguments: aCollection;
		  yourself
]

{ #category : 'initialization' }
WasmComponentFunctionCall >> function: aFunction arguments: aCollection [
	"The copy keeps its size, which says where the results are in the memory of the call."

	function := aFunction.
	arguments := aCollection asArray
]

{ #category : 'private' }
WasmComponentFunctionCall >> prepare [
	"Write the arguments. A long list takes time, and the other processes can work meanwhile."

	self newFutureForValues: arguments size + self resultCount.
	function writeNativeTo: future native.
	transfer := function instance newTransferFor: self.
	self keepErrorOf: [ function type writeArguments: arguments in: future with: transfer ]
]

{ #category : 'private' }
WasmComponentFunctionCall >> readAnswer [

	function type resultType ifNotNil: [ :type |
		self keepErrorOf: [ answer := type readAt: (future valueAt: arguments size) offset: 0 with: transfer ] ]
]

{ #category : 'private' }
WasmComponentFunctionCall >> readResult [
	"The process of the caller reads it: see #readAnswer."

	
]

{ #category : 'releasing' }
WasmComponentFunctionCall >> release [

	transfer ifNotNil: [ transfer takeBack ].
	super release
]

{ #category : 'private' }
WasmComponentFunctionCall >> result [

	^ function type resultType ifNotNil: [ :type | type valueFrom: answer ]
]

{ #category : 'private' }
WasmComponentFunctionCall >> resultCount [

	^ function type resultType ifNil: [ 0 ] ifNotNil: [ 1 ]
]

{ #category : 'private' }
WasmComponentFunctionCall >> start [

	transfer settle.
	future address: (store library call: #wasmtime_component_func_call_async with: {
				 future native.
				 store context.
				 (future valueAt: 0).
				 arguments size.
				 (future valueAt: arguments size).
				 self resultCount.
				 (future buffer + 8) })
]
