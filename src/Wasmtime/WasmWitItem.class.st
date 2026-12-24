"
I am something that a component needs or gives, as WIT describes it. WIT is the language in which components say what they offer: see https://component-model.bytecodealliance.org/design/wit.html

My subclasses are the functions, the interfaces, the resources, the modules and the types of values. I print myself in WIT.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""log"" (func (param ""message"" string))))'.
	(component imports at: 'log') printString ""'func(message: string)'""

A WasmWitReader makes my instances from what C knows.
"
Class {
	#name : 'WasmWitItem',
	#superclass : 'Object',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'accessing' }
WasmWitItem class >> kinds [
	"In the order of the numbers of wasmtime_component_item_kind_t."

	^ {
		  WasmWitComponent.
		  WasmWitInterface.
		  WasmWitModule.
		  WasmWitFunction.
		  WasmWitResource.
		  WasmWitComponent.
		  WasmWitType }
]

{ #category : 'reading' }
WasmWitItem class >> readFrom: anAddress named: aName with: aReader [
	"What C has at this address, which is the field 'of' of a wasmtime_component_item_t."

	self subclassResponsibility
]

{ #category : 'testing' }
WasmWitItem >> isFunction [

	^ false
]

{ #category : 'testing' }
WasmWitItem >> isResource [

	^ false
]

{ #category : 'accessing' }
WasmWitItem >> items [
	"What I hold, by name. Only an interface holds something."

	^ OrderedDictionary new
]

{ #category : 'accessing' }
WasmWitItem >> kindName [
	"What I am, in one word."

	^ self subclassResponsibility
]

{ #category : 'printing' }
WasmWitItem >> printDeclarationOf: aName on: aStream [
	"A line of WIT, for an interface."

	aStream << aName << ': '.
	self printOn: aStream.
	aStream << ';'
]

{ #category : 'printing' }
WasmWitItem >> summary [
	"Me in one line."

	^ self printString
]
