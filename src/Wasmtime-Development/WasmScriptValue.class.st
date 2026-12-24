"
I am a value in a script of the test suite. It gives me to a function, or expects me from one. I come from the JSON that wasm-tools makes. My subclasses are the kinds that exist.

Example:

	(WasmScriptValue from: { 'type' -> 'i32'. 'value' -> '-1' } asDictionary) matches: 16rFFFFFFFF in: nil ""true""
"
Class {
	#name : 'WasmScriptValue',
	#superclass : 'Object',
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScriptValue class >> from: aDictionary [
	"The value that the JSON describes."

	| type text |
	type := aDictionary at: 'type'.
	text := aDictionary at: 'value' ifAbsent: [ nil ].
	type = 'either' ifTrue: [ ^ WasmScriptChoice of: ((aDictionary at: 'values') collect: [ :each | self from: each ]) ].
	type = 'v128' ifTrue: [ ^ WasmScriptVector laneType: (aDictionary at: 'lane_type') texts: text ].
	(#( 'i32' 'i64' 'f32' 'f64' ) includes: type) ifTrue: [ ^ WasmScriptNumber type: type text: text ].
	^ WasmScriptReference name: type text: text
]

{ #category : 'testing' }
WasmScriptValue class >> isAbstract [

	^ self == WasmScriptValue
]

{ #category : 'testing' }
WasmScriptValue >> matches: anObject in: aScript [
	"Whether this result of a function is what I am."

	^ self subclassResponsibility
]

{ #category : 'converting' }
WasmScriptValue >> objectIn: aScript [
	"What a function gets for me."

	^ self subclassResponsibility
]
