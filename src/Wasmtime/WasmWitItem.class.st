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

{ #category : 'printing' }
WasmWitItem class >> printDeclarationsOf: someItems as: aWord on: aStream [
	"What an interface or a component holds, one tab further than the line before. The word comes before each of them. The functions of a resource are inside the resource."

	someItems keysAndValuesDo: [ :itemName :item |
			(item isFunction and: [ item isOfResource ]) ifFalse: [
					| text |
					text := String streamContents: [ :stream |
							        stream << aWord.
							        item printDeclarationOf: itemName among: someItems on: stream ].
					text linesDo: [ :line |
							aStream
								cr;
								tab;
								<< line ] ] ]
]

{ #category : 'reading' }
WasmWitItem class >> readFrom: anAddress named: aName with: aReader [
	"What C has at this address, which is the field 'of' of a wasmtime_component_item_t."

	self subclassResponsibility
]

{ #category : 'linking' }
WasmWitItem >> definitionNamed: aName from: aGivenInterface for: aLinker [
	"What defines me in C for a component that needs me, or nil when nothing is to define. What nobody gave is told to the linker."

	self subclassResponsibility
]

{ #category : 'accessing' }
WasmWitItem >> droppedResource [
	"The resource that I take for good and do nothing else with, or nil. The functions that WasmComponentBinary adds are such ones."

	^ nil
]

{ #category : 'running' }
WasmWitItem >> externNamed: aName in: anInterface [
	"What stands for me in an instance."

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

{ #category : 'testing' }
WasmWitItem >> isType [
	"Whether I am only a name for something, so that nobody has to give me."

	^ false
]

{ #category : 'testing' }
WasmWitItem >> isValue [
	"Whether an instance has something for me that can be used. A type is only a name."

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
WasmWitItem >> printDeclarationOf: aName among: someItems on: aStream [
	"The same, when I need to know what else the interface holds."

	self printDeclarationOf: aName on: aStream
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
