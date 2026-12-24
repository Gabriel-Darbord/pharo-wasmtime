"
I am an interface of WIT: a name for some functions, and for the types and the resources that they use.

Example:

	| component |
	component := WasmComponent fromText: '(component
		(import ""my:app/clock"" (instance (export ""now"" (func (result u64))))))'.
	(component imports at: 'my:app/clock') functions first name ""'now'""

Instance variables:
- name: my name, such as wasi:cli/environment@0.2.6
- items: what I hold, in the order of the component, an OrderedDictionary of WasmWitItem by name
"
Class {
	#name : 'WasmWitInterface',
	#superclass : 'WasmWitItem',
	#instVars : [
		'name',
		'items'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitInterface class >> named: aName items: aDictionary [

	^ self new
		  name: aName items: aDictionary;
		  yourself
]

{ #category : 'reading' }
WasmWitInterface class >> readFrom: anAddress named: aName with: aReader [

	^ self named: aName items: (aReader interfaceItemsOf: (anAddress pointerAtOffset: 0))
]

{ #category : 'accessing' }
WasmWitInterface >> functions [
	"My functions, with those of my resources."

	^ items values select: [ :each | each isFunction ]
]

{ #category : 'accessing' }
WasmWitInterface >> items [

	^ items
]

{ #category : 'accessing' }
WasmWitInterface >> kindName [

	^ 'interface'
]

{ #category : 'accessing' }
WasmWitInterface >> name [

	^ name
]

{ #category : 'initialization' }
WasmWitInterface >> name: aName items: aDictionary [

	name := aName.
	items := aDictionary
]

{ #category : 'printing' }
WasmWitInterface >> printOn: aStream [
	"The functions of a resource are inside the resource."

	aStream << 'interface {'.
	items keysAndValuesDo: [ :itemName :item |
			(item isFunction and: [ item isOfResource ]) ifFalse: [
					aStream
						cr;
						tab.
					item isResource
						ifTrue: [ self printResource: item named: itemName on: aStream ]
						ifFalse: [ item printDeclarationOf: itemName on: aStream ] ] ].
	aStream
		cr;
		nextPut: $}
]

{ #category : 'printing' }
WasmWitInterface >> printResource: aResource named: aName on: aStream [

	| functions |
	functions := self functions select: [ :each | each resourceName = aName ].
	aStream << 'resource ' << aName.
	functions ifEmpty: [ ^ aStream nextPut: $; ].
	aStream << ' {'.
	functions do: [ :each |
			aStream
				cr;
				tab;
				tab.
			each printDeclarationOf: each shortName on: aStream ].
	aStream
		cr;
		tab;
		nextPut: $}
]

{ #category : 'accessing' }
WasmWitInterface >> resources [
	"The resources that I define or use."

	^ items values select: [ :each | each isResource ]
]

{ #category : 'printing' }
WasmWitInterface >> summary [

	^ '{1} functions' format: { self functions size }
]
