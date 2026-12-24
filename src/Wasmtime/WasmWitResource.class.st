"
I am a kind of resource: a thing that stays on one side, in the component or in Pharo, while the other side holds a handle of it. A file or a connection is such a thing.

Two of me are never equal, even with the same name.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""my:app/files"" (instance (export ""file"" (type (sub resource))))))'.
	((component imports at: 'my:app/files') items at: 'file') name ""'file'""

Instance variables:
- name: my name in the interface that defines me
"
Class {
	#name : 'WasmWitResource',
	#superclass : 'WasmWitItem',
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

{ #category : 'reading' }
WasmWitResource class >> readFrom: anAddress named: aName with: aReader [
	"The first interface that shows a resource defines its name."

	| resource |
	resource := aReader resourceAt: (anAddress pointerAtOffset: 0).
	resource name ifNil: [ resource name: aName ].
	^ resource
]

{ #category : 'testing' }
WasmWitResource >> isResource [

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

{ #category : 'printing' }
WasmWitResource >> printOn: aStream [
	"A component can hide the name of a resource."

	aStream << 'resource ' << (name ifNil: [ 'without a name' ])
]
