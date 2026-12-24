"
I am a kind of resource: a thing that stays on one side, in the component or in Pharo, while the other side holds a handle of it. A file or a connection is such a thing.

Two of me are never equal, even with the same name.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""my:app/files"" (instance (export ""file"" (type (sub resource))))))'.
	((component imports at: 'my:app/files') items at: 'file') name ""'file'""

Instance variables:
- name: my name in the interface that defines me
- number: what C knows me by when Pharo has the objects, or nil when the component has them
- dropName: the name of the function that drops a resource of the component, see WasmComponentBinary

Class variables:
- LastNumber: the number that was given last
"
Class {
	#name : 'WasmWitResource',
	#superclass : 'WasmWitItem',
	#instVars : [
		'name',
		'number',
		'dropName'
	],
	#classVars : [
		'LastNumber'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitResource class >> given [
	"A resource that a component imports. The number is its own, as long as the image has not made 4 billion of them."

	LastNumber := (LastNumber ifNil: [ 0 ]) + 1 bitAnd: 16rFFFFFFFF.
	^ self new
		  number: LastNumber;
		  yourself
]

{ #category : 'reading' }
WasmWitResource class >> readFrom: anAddress named: aName with: aReader [
	"The first interface that shows a resource defines its name."

	| resource |
	resource := aReader resourceAt: (anAddress pointerAtOffset: 0).
	resource name ifNil: [ resource name: aName ].
	^ resource
]

{ #category : 'linking' }
WasmWitResource >> defineOn: anAddress at: aName for: aLinker [

	aLinker defineResource: self on: anAddress at: aName
]

{ #category : 'linking' }
WasmWitResource >> definitionNamed: aName from: aGivenInterface for: aLinker [
	"I need nobody: any object of Pharo can be one of mine. But the user can ask to know when a component drops one."

	aLinker dropper: (aGivenInterface dropperFor: self named: aName) for: self
]

{ #category : 'accessing' }
WasmWitResource >> dropName [
	"The name of the function that drops one of mine: see WasmComponentBinary."

	^ dropName
]

{ #category : 'accessing' }
WasmWitResource >> dropName: aString [

	dropName := aString
]

{ #category : 'running' }
WasmWitResource >> externNamed: aName in: anInterface [

	^ anInterface resourceNamed: aName
]

{ #category : 'testing' }
WasmWitResource >> isGiven [
	"Whether the component imports me, so that Pharo has the objects."

	^ number isNotNil
]

{ #category : 'testing' }
WasmWitResource >> isResource [

	^ true
]

{ #category : 'testing' }
WasmWitResource >> isValue [

	^ true
]

{ #category : 'accessing' }
WasmWitResource >> kindName [

	^ 'resource'
]

{ #category : 'accessing' }
WasmWitResource >> name [

	^ name
]

{ #category : 'accessing' }
WasmWitResource >> name: aString [

	name := aString
]

{ #category : 'testing' }
WasmWitResource >> needsDrop [
	"Whether my component has no function yet that drops one of mine."

	^ self isGiven not and: [ dropName isNil ]
]

{ #category : 'accessing' }
WasmWitResource >> number [
	"What C knows me by when Pharo gives me, or nil for a resource of the component."

	^ number
]

{ #category : 'accessing' }
WasmWitResource >> number: anInteger [

	number := anInteger
]

{ #category : 'printing' }
WasmWitResource >> printDeclarationOf: aName among: someItems on: aStream [

	| functions |
	functions := someItems values select: [ :each | each isFunction and: [ each resourceName = aName ] ].
	aStream << 'resource ' << aName.
	functions ifEmpty: [ ^ aStream nextPut: $; ].
	aStream << ' {'.
	functions do: [ :each |
			aStream
				cr;
				tab.
			each printDeclarationOf: each shortName on: aStream ].
	aStream
		cr;
		nextPut: $}
]

{ #category : 'printing' }
WasmWitResource >> printOn: aStream [
	"A component can hide the name of a resource."

	aStream << 'resource ' << (name ifNil: [ 'without a name' ])
]
