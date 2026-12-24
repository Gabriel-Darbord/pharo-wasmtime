"
I stand for a whole component that an interface holds. This library cannot use it. The rest of the interface works.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""my:app/parts"" (instance (export ""inner"" (component)))))'.
	((component imports at: 'my:app/parts') items at: 'inner') kindName ""'component'""
"
Class {
	#name : 'WasmWitComponent',
	#superclass : 'WasmWitItem',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'reading' }
WasmWitComponent class >> readFrom: anAddress named: aName with: aReader [

	^ self new
]

{ #category : 'linking' }
WasmWitComponent >> definitionNamed: aName from: aGivenInterface for: aLinker [
	"Wasmtime has no function to give a component to another one. A tool such as wac puts them together before."

	WasmLinkError signal:
		('The component needs another component as {1}, which Wasmtime cannot give it. Put the two together before.' format:
			 { (aGivenInterface fullNameOf: aName) })
]

{ #category : 'accessing' }
WasmWitComponent >> kindName [

	^ 'component'
]

{ #category : 'printing' }
WasmWitComponent >> printOn: aStream [

	aStream << 'component'
]
