"
I am a type that WIT defines under a name: a record, a variant, an enum or a set of flags. I print my name when I know it. #definition has the whole.

Example:

	(WasmWitEnum of: #(small large)) definition ""'enum { small, large }'""

Instance variables:
- name: my name in the interface that defines me, or nil
"
Class {
	#name : 'WasmWitDefinedType',
	#superclass : 'WasmWitType',
	#instVars : [
		'name'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'printing' }
WasmWitDefinedType >> definition [
	"All of me in WIT. An interface can hide my name, then I have none."

	^ String streamContents: [ :stream |
			  stream << self keyword << ' '.
			  name ifNotNil: [ stream << name << ' ' ].
			  stream << '{ '.
			  self printPartsOn: stream.
			  stream << ' }' ]
]

{ #category : 'testing' }
WasmWitDefinedType >> isDefinedByName [

	^ true
]

{ #category : 'accessing' }
WasmWitDefinedType >> keyword [
	"The word that begins my definition in WIT."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
WasmWitDefinedType >> name [

	^ name
]

{ #category : 'accessing' }
WasmWitDefinedType >> name: aString [

	name := aString
]

{ #category : 'private' }
WasmWitDefinedType >> placeOf: aName in: someNames of: aKind [
	"Names are symbols here, and a string is as good. When there is no such name, the error says which there are."

	(aName isString and: [ someNames includes: aName ]) ifTrue: [ ^ someNames indexOf: aName ].
	^ WasmValueError signalReason: ('{1} is no {2} of {3}. There are: {4}.' format: {
				   (aName printString truncateWithElipsisTo: 100).
				   aKind.
				   (name ifNil: [ 'this ' , self keyword ]).
				   (', ' join: someNames) })
]

{ #category : 'printing' }
WasmWitDefinedType >> printDeclarationOf: aName on: aStream [

	aName = name ifFalse: [ ^ super printDeclarationOf: aName on: aStream ].
	aStream << self definition
]

{ #category : 'printing' }
WasmWitDefinedType >> printOn: aStream [

	aStream << (name ifNil: [ self definition ])
]

{ #category : 'printing' }
WasmWitDefinedType >> printPartsOn: aStream [
	"What is between the braces of my definition."

	self subclassResponsibility
]

{ #category : 'printing' }
WasmWitDefinedType >> summary [

	^ self definition
]
