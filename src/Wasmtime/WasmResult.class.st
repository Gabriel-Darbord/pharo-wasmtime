"
I am a value of the type result of WIT: what went well, or what went wrong.

You meet me inside other values, such as a list of results. A function that answers a result gives the value itself, or signals a WasmResultError.

A function of Pharo that a component calls answers me to say that something went wrong:

	WasmResult failedWith: #'not-found'.

It can answer any other object when all went well, or me again:

	(WasmResult ok: 42) value ""42""

Instance variables:
- isOk: whether all went well
- value: what the function gives then, or what it says about the error. Nil when the type has no value there
"
Class {
	#name : 'WasmResult',
	#superclass : 'Object',
	#instVars : [
		'isOk',
		'value'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmResult class >> failed [
	"Something went wrong, and there is nothing to say about it."

	^ self failedWith: nil
]

{ #category : 'instance creation' }
WasmResult class >> failedWith: anObject [

	^ self isOk: false value: anObject
]

{ #category : 'instance creation' }
WasmResult class >> isOk: aBoolean value: anObject [

	^ self new
		  isOk: aBoolean value: anObject;
		  yourself
]

{ #category : 'instance creation' }
WasmResult class >> ok [
	"All went well, and there is no value."

	^ self ok: nil
]

{ #category : 'instance creation' }
WasmResult class >> ok: anObject [

	^ self isOk: true value: anObject
]

{ #category : 'comparing' }
WasmResult >> = anObject [

	^ self class = anObject class and: [ isOk = anObject isOk and: [ value = anObject value ] ]
]

{ #category : 'comparing' }
WasmResult >> hash [

	^ isOk hash bitXor: value hash
]

{ #category : 'testing' }
WasmResult >> isOk [

	^ isOk
]

{ #category : 'initialization' }
WasmResult >> isOk: aBoolean value: anObject [

	isOk := aBoolean.
	value := anObject
]

{ #category : 'printing' }
WasmResult >> printOn: aStream [

	aStream << (isOk
		 ifTrue: [ 'ok(' ]
		 ifFalse: [ 'error(' ]).
	value ifNotNil: [ aStream print: value ].
	aStream << ')'
]

{ #category : 'accessing' }
WasmResult >> value [

	^ value
]

{ #category : 'accessing' }
WasmResult >> valueOrSignal [
	"The value, or a WasmResultError."

	isOk ifFalse: [ WasmResultError signalValue: value ].
	^ value
]
