"
I am an interface on its way to C: what defines each function, resource, module and interface in it, by name.

Example:

	WasmInterfaceDefinition holding: OrderedDictionary new

Instance variables:
- definitions: an OrderedDictionary of objects that understand #defineOn:at:for:, by name
"
Class {
	#name : 'WasmInterfaceDefinition',
	#superclass : 'Object',
	#instVars : [
		'definitions'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmInterfaceDefinition class >> holding: someDefinitions [

	^ self new
		  definitions: someDefinitions;
		  yourself
]

{ #category : 'linking' }
WasmInterfaceDefinition >> defineOn: anAddress at: aName for: aLinker [

	aLinker defineInterface: definitions on: anAddress at: aName
]

{ #category : 'initialization' }
WasmInterfaceDefinition >> definitions: someDefinitions [

	definitions := someDefinitions
]
