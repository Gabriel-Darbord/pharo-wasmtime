"
I am f32 or f64, the types of WIT for floats. In Pharo my values are floats. I take any number. An f32 keeps about seven digits of it.

Example:

	WasmWitFloat all last printString ""'f64'""

Instance variables:
- name: my name in WIT
- valueKind: my number among the values of C
"
Class {
	#name : 'WasmWitFloat',
	#superclass : 'WasmWitType',
	#instVars : [
		'name',
		'valueKind'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'accessing' }
WasmWitFloat class >> all [

	^ {
		  (self name: 'f32' kind: 9).
		  (self name: 'f64' kind: 10) }
]

{ #category : 'instance creation' }
WasmWitFloat class >> name: aName kind: aNumber [

	^ self new
		  setName: aName kind: aNumber;
		  yourself
]

{ #category : 'reading' }
WasmWitFloat class >> readKind: aNumber from: anAddress with: aReader [
	"For floats, the numbers of the types and those of the values are the same."

	^ self all detect: [ :each | each valueKind = aNumber ]
]

{ #category : 'testing' }
WasmWitFloat >> isSingle [

	^ valueKind = 9
]

{ #category : 'comparing' }
WasmWitFloat >> parts [

	^ { name }
]

{ #category : 'printing' }
WasmWitFloat >> printOn: aStream [

	aStream << name
]

{ #category : 'reading' }
WasmWitFloat >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ self isSingle
		  ifTrue: [ anAddress float32AtOffset: anOffset ]
		  ifFalse: [ anAddress float64AtOffset: anOffset ]
]

{ #category : 'initialization' }
WasmWitFloat >> setName: aName kind: aNumber [

	name := aName.
	valueKind := aNumber
]

{ #category : 'accessing' }
WasmWitFloat >> valueKind [

	^ valueKind
]

{ #category : 'writing' }
WasmWitFloat >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	anObject isNumber ifFalse: [ ^ self refuse: anObject ].
	self isSingle
		ifTrue: [ anAddress float32AtOffset: anOffset + ComponentValueContent put: anObject asFloat ]
		ifFalse: [ anAddress float64AtOffset: anOffset + ComponentValueContent put: anObject asFloat ].
	anAddress uint8AtOffset: anOffset put: valueKind
]
