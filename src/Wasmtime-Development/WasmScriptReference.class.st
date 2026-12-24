"
I am a reference. The scripts give and expect numbers in the place of objects of the host.

Example:

	(WasmScriptReference name: 'externref' text: '7') matches: 7 in: nil ""true""

Instance variables:
- name: the type, such as externref
- text: the number of the object, null, or nil when any object of the type is right
"
Class {
	#name : 'WasmScriptReference',
	#superclass : 'WasmScriptValue',
	#instVars : [
		'name',
		'text'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScriptReference class >> name: aName text: aStringOrNil [

	^ self new
		  name: aName text: aStringOrNil;
		  yourself
]

{ #category : 'testing' }
WasmScriptReference >> isNull [
	"A type such as nullref has no other value."

	^ text = 'null' or: [ #( 'refnull' 'nullref' 'nullfuncref' 'nullexternref' 'nullexnref' ) includes: name ]
]

{ #category : 'testing' }
WasmScriptReference >> matches: anObject in: aScript [

	self isNull ifTrue: [ ^ anObject isNil ].
	anObject ifNil: [ ^ false ].
	text ifNil: [ ^ self matchesTypeOf: anObject ].
	^ (name = 'anyref'
		   ifTrue: [ aScript unwrap: anObject ]
		   ifFalse: [ anObject ]) = text asInteger
]

{ #category : 'private' }
WasmScriptReference >> matchesTypeOf: anObject [
	"An integer stands for a reference i31."

	name = 'funcref' ifTrue: [ ^ anObject isKindOf: WasmFunction ].
	name = 'externref' ifTrue: [ ^ true ].
	anObject isInteger ifTrue: [ ^ #( 'i31ref' 'eqref' 'anyref' ) includes: name ].
	name = 'arrayref' ifTrue: [ ^ anObject isArray ].
	name = 'structref' ifTrue: [ ^ anObject isStruct ].
	name = 'eqref' ifTrue: [ ^ anObject isArray or: [ anObject isStruct ] ].
	name = 'exnref' ifTrue: [ ^ anObject isException ].
	^ name = 'anyref'
]

{ #category : 'initialization' }
WasmScriptReference >> name: aName text: aStringOrNil [

	name := aName.
	text := aStringOrNil
]

{ #category : 'converting' }
WasmScriptReference >> objectIn: aScript [
	"An object of the host is a number here. For the type any, WebAssembly wraps it."

	self isNull ifTrue: [ ^ nil ].
	^ name = 'anyref'
		  ifTrue: [ aScript wrap: text asInteger ]
		  ifFalse: [ text asInteger ]
]

{ #category : 'printing' }
WasmScriptReference >> printOn: aStream [

	aStream << name.
	text ifNotNil: [ aStream << ' ' << text ]
]
