"
I am the memory of C for one call of a component: the two addresses that every WasmFuture has, one empty value, the answer of a function of Pharo, the function or the instance, then the arguments and the result.

A value of C can hold others, so each of them is freed before my memory. This happens once, whatever ended the call.

Example, the size for two arguments and a result:

	WasmComponentFuture sizeFor: 3

Instance variables:
- valueCount: how many arguments and results there are
"
Class {
	#name : 'WasmComponentFuture',
	#superclass : 'WasmFuture',
	#instVars : [
		'valueCount'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'accessing' }
WasmComponentFuture class >> sizeFor: aNumber [
	"What a call with so many values needs beside the two addresses at the beginning."

	^ 2 + aNumber * ComponentValueSize + ComponentFunctionSize
]

{ #category : 'accessing' }
WasmComponentFuture >> answerValue [
	"The value that a function of Pharo answers, until C takes it."

	^ buffer + 16 + ComponentValueSize
]

{ #category : 'accessing' }
WasmComponentFuture >> emptyValue [
	"A value of C that stays empty. It is copied for a new one."

	^ buffer + 16
]

{ #category : 'initialization' }
WasmComponentFuture >> initialize [

	super initialize.
	valueCount := 0
]

{ #category : 'accessing' }
WasmComponentFuture >> native [
	"The function that is called, or the instance that is made."

	^ buffer + 16 + (2 * ComponentValueSize)
]

{ #category : 'releasing' }
WasmComponentFuture >> releaseContent [
	"A value can hold others. C knows how to free them all. A value that was never written is false, which holds nothing."

	self releaseValue: self answerValue.
	0 to: valueCount - 1 do: [ :index | self releaseValue: (self valueAt: index) ]
]

{ #category : 'releasing' }
WasmComponentFuture >> releaseValue: anAddress [
	"The kinds before the one of strings hold no memory."

	(anAddress uint8AtOffset: 0) < 12 ifTrue: [ ^ self ].
	runtime library call: #wasmtime_component_val_delete with: { anAddress }
]

{ #category : 'accessing' }
WasmComponentFuture >> valueAt: anIndex [
	"The address of an argument or of a result. The first one has the index 0."

	^ self native + ComponentFunctionSize + (anIndex * ComponentValueSize)
]

{ #category : 'accessing' }
WasmComponentFuture >> valueCount: aNumber [
	"How many arguments and results there are."

	valueCount := aNumber
]
