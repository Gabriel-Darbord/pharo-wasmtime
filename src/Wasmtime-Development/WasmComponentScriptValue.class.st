"
I am a value in a script about components. The table in docs/component-values.md says which object of Pharo stands for me.

Example:

	| value |
	value := WasmComponentScriptValue from: { 'type' -> 'option'. 'value' -> { 'type' -> 'u8'. 'value' -> '7' } asDictionary } asDictionary.
	value objectIn: nil. ""7""
	value matches: 8 in: nil ""false""

Instance variables:
- type: the kind of WIT, such as list or u8
- content: what the JSON has for the value: a text, a boolean, nil, or the values inside me
"
Class {
	#name : 'WasmComponentScriptValue',
	#superclass : 'WasmScriptValue',
	#instVars : [
		'type',
		'content'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmComponentScriptValue class >> from: aDictionary [

	^ self type: (aDictionary at: 'type') content: (aDictionary at: 'value')
]

{ #category : 'accessing' }
WasmComponentScriptValue class >> makers [
	"The method that makes the object of Pharo for each type. All others are integers."

	^ {
		  ('bool' -> #content).
		  ('string' -> #content).
		  ('char' -> #character).
		  ('f32' -> #float32).
		  ('f64' -> #float64).
		  ('enum' -> #symbol).
		  ('flags' -> #flags).
		  ('list' -> #elements).
		  ('tuple' -> #elements).
		  ('record' -> #record).
		  ('map' -> #map).
		  ('variant' -> #variant).
		  ('option' -> #option).
		  ('result' -> #result) } asDictionary
]

{ #category : 'accessing' }
WasmComponentScriptValue class >> matchers [
	"The method that compares, for each type that can have other values inside. All others are compared with their object."

	^ {
		  ('f32' -> #matchesFloat:).
		  ('f64' -> #matchesFloat:).
		  ('list' -> #matchesElements:).
		  ('tuple' -> #matchesElements:).
		  ('record' -> #matchesRecord:).
		  ('variant' -> #matchesVariant:).
		  ('option' -> #matchesOption:).
		  ('result' -> #matchesResult:) } asDictionary
]

{ #category : 'instance creation' }
WasmComponentScriptValue class >> type: aString content: anObject [

	^ self new
		  type: aString content: anObject;
		  yourself
]

{ #category : 'making' }
WasmComponentScriptValue >> character [

	^ content first
]

{ #category : 'accessing' }
WasmComponentScriptValue >> content [

	^ content
]

{ #category : 'making' }
WasmComponentScriptValue >> elements [

	^ content collect: [ :each | self objectInside: each ] as: Array
]

{ #category : 'making' }
WasmComponentScriptValue >> flags [

	^ content collect: [ :each | each asSymbol ] as: Set
]

{ #category : 'making' }
WasmComponentScriptValue >> float32 [
	"The text has the bits."

	^ Float fromIEEE32Bit: content asInteger
]

{ #category : 'making' }
WasmComponentScriptValue >> float64 [

	^ Float fromIEEE64Bit: content asInteger
]

{ #category : 'private' }
WasmComponentScriptValue >> inside: aDictionary [
	"A value in this one, or nil when there is none."

	^ aDictionary ifNotNil: [ self class from: aDictionary ]
]

{ #category : 'making' }
WasmComponentScriptValue >> integer [

	^ content asInteger
]

{ #category : 'private' }
WasmComponentScriptValue >> is: aDictionary at: anObject [
	"Whether the value in this one is the object. No value is nil."

	^ (self inside: aDictionary) ifNil: [ anObject isNil ] ifNotNil: [ :value | value matches: anObject in: nil ]
]

{ #category : 'testing' }
WasmComponentScriptValue >> isOk [
	"For a result."

	^ content includesKey: 'Ok'
]

{ #category : 'making' }
WasmComponentScriptValue >> map [

	^ content collect: [ :each | (self objectInside: each first) -> (self objectInside: each second) ] as: Dictionary
]

{ #category : 'testing' }
WasmComponentScriptValue >> matches: anObject in: aScript [

	^ self perform: (self class matchers at: type ifAbsent: [ ^ (self objectIn: aScript) = anObject ]) with: anObject
]

{ #category : 'comparing' }
WasmComponentScriptValue >> matchesElements: aCollection [

	^ aCollection size = content size and: [
		  (1 to: content size) allSatisfy: [ :index | self is: (content at: index) at: (aCollection at: index) ] ]
]

{ #category : 'comparing' }
WasmComponentScriptValue >> matchesFloat: aNumber [

	| float |
	float := self objectIn: nil.
	^ float isNaN
		  ifTrue: [ aNumber isNaN ]
		  ifFalse: [ float asIEEE64BitWord = aNumber asIEEE64BitWord ]
]

{ #category : 'comparing' }
WasmComponentScriptValue >> matchesOption: anObject [

	content ifNil: [ ^ anObject isNil ].
	anObject ifNil: [ ^ false ].
	^ self is: content at: ((content at: 'type') = 'option'
			   ifTrue: [ anObject value ]
			   ifFalse: [ anObject ])
]

{ #category : 'comparing' }
WasmComponentScriptValue >> matchesRecord: aDictionary [

	^ aDictionary keys asArray = (content collect: [ :each | each first asSymbol ] as: Array) and: [
		  content allSatisfy: [ :each | self is: each second at: (aDictionary at: each first asSymbol) ] ]
]

{ #category : 'comparing' }
WasmComponentScriptValue >> matchesResult: aResult [

	^ aResult isOk = self isOk and: [ self is: self payload at: aResult value ]
]

{ #category : 'comparing' }
WasmComponentScriptValue >> matchesVariant: anObject [

	| payload |
	payload := content at: 'payload' ifAbsent: [ nil ].
	payload ifNil: [ ^ anObject = self variant ].
	^ anObject key = (content at: 'case') asSymbol and: [ self is: payload at: anObject value ]
]

{ #category : 'converting' }
WasmComponentScriptValue >> objectIn: aScript [

	^ self perform: (self class makers at: type ifAbsent: [ #integer ])
]

{ #category : 'private' }
WasmComponentScriptValue >> objectInside: aDictionary [

	^ (self inside: aDictionary) ifNotNil: [ :value | value objectIn: nil ]
]

{ #category : 'making' }
WasmComponentScriptValue >> option [
	"An option in an option needs a WasmSome."

	content ifNil: [ ^ nil ].
	^ (content at: 'type') = 'option'
		  ifTrue: [ WasmSome of: (self objectInside: content) ]
		  ifFalse: [ self objectInside: content ]
]

{ #category : 'private' }
WasmComponentScriptValue >> payload [
	"For a result."

	^ content at: (self isOk
			   ifTrue: [ 'Ok' ]
			   ifFalse: [ 'Err' ])
]

{ #category : 'printing' }
WasmComponentScriptValue >> printOn: aStream [

	aStream print: (self objectIn: nil)
]

{ #category : 'making' }
WasmComponentScriptValue >> record [

	^ content collect: [ :each | each first asSymbol -> (self objectInside: each second) ] as: OrderedDictionary
]

{ #category : 'making' }
WasmComponentScriptValue >> result [

	^ WasmResult isOk: self isOk value: (self objectInside: self payload)
]

{ #category : 'making' }
WasmComponentScriptValue >> symbol [

	^ content asSymbol
]

{ #category : 'accessing' }
WasmComponentScriptValue >> type [

	^ type
]

{ #category : 'initialization' }
WasmComponentScriptValue >> type: aString content: anObject [

	type := aString.
	content := anObject
]

{ #category : 'making' }
WasmComponentScriptValue >> variant [

	| name |
	name := (content at: 'case') asSymbol.
	^ (content at: 'payload' ifAbsent: [ nil ]) ifNil: [ name ] ifNotNil: [ :payload | name -> (self objectInside: payload) ]
]
