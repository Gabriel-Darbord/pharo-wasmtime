"
An object of Pharo cannot become a value of the type that a component needs. I say where in the whole object the wrong part is. A wrong argument stops the call before the component runs.

Example:

	| instance |
	instance := (WasmComponent fromText: '(component
		(core module $code
			(memory (export ""memory"") 1)
			(func (export ""realloc"") (param i32 i32 i32 i32) (result i32) i32.const 16)
			(func (export ""size"") (param i32 i32) (result i32) local.get 1))
		(core instance $code (instantiate $code))
		(func (export ""size"") (param ""numbers"" (list u8)) (result u32)
			(canon lift (core func $code ""size"")
				(memory (core memory $code ""memory"")) (realloc (core func $code ""realloc"")))))') instantiate.
	[ (instance at: 'size') value: #( 1 2 300 ) ]
		on: WasmValueError
		do: [ :error | error messageText ] ""'argument 1 (numbers), element 3: 300 is not a value of type u8.'""

Instance variables:
- places: where the wrong part is, from the inside to the outside
- reason: what is wrong with it
"
Class {
	#name : 'WasmValueError',
	#superclass : 'WasmArgumentError',
	#instVars : [
		'places',
		'reason'
	],
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}

{ #category : 'signalling' }
WasmValueError class >> refuse: anObject as: aType [

	self signalReason: ('{1} is not a value of type {2}.' format: {
				 (anObject printString truncateWithElipsisTo: 100).
				 aType })
]

{ #category : 'signalling' }
WasmValueError class >> signalReason: aString [

	^ self new
		  reason: aString;
		  signal
]

{ #category : 'initialization' }
WasmValueError >> initialize [

	super initialize.
	places := OrderedCollection new
]

{ #category : 'accessing' }
WasmValueError >> messageText [

	places ifEmpty: [ ^ reason ].
	^ '{1}: {2}' format: {
			  (', ' join: self places).
			  reason }
]

{ #category : 'signalling' }
WasmValueError >> passFrom: aPlace [
	"Go on to the next handler, which knows more about the place."

	places add: aPlace.
	self pass
]

{ #category : 'accessing' }
WasmValueError >> places [
	"Where the wrong part is, from the outside to the inside."

	^ places reversed asArray
]

{ #category : 'accessing' }
WasmValueError >> reason [

	^ reason
]

{ #category : 'accessing' }
WasmValueError >> reason: aString [

	reason := aString
]
