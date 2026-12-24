"
I stand for a module of WebAssembly that a component needs as it is, or gives. This is rare: tools put the modules inside the component.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""engine"" (core module)))'.
	(component imports at: 'engine') kindName ""'module'""
"
Class {
	#name : 'WasmWitModule',
	#superclass : 'WasmWitItem',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'reading' }
WasmWitModule class >> readFrom: anAddress named: aName with: aReader [

	^ self new
]

{ #category : 'linking' }
WasmWitModule >> definitionNamed: aName from: aGivenInterface for: aLinker [

	^ (aGivenInterface moduleNamed: aName) ifNil: [ aLinker miss: 'the module ' , (aGivenInterface fullNameOf: aName) ]
]

{ #category : 'accessing' }
WasmWitModule >> kindName [

	^ 'module'
]

{ #category : 'printing' }
WasmWitModule >> printOn: aStream [

	aStream << 'core module'
]
