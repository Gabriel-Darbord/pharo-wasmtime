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

{ #category : 'accessing' }
WasmWitComponent >> kindName [

	^ 'component'
]

{ #category : 'printing' }
WasmWitComponent >> printOn: aStream [

	aStream << 'component'
]
