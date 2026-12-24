"
I hold what the user gives for one interface that a component needs: a block for a function, an object for the whole interface, or both. A block goes before the object.

Example:

	| given |
	given := WasmGivenInterface named: 'my:app/log'.
	given at: 'write' do: [ :message | Transcript show: message ].
	given at: '[resource-drop]file' do: [ :file | file close ].
	given object

A name without a version stands for each version.

Instance variables:
- object: the object that answers for the interface, or nil
- functions: the blocks, by the name of the function
- interfaces: the WasmGivenInterface inside me, by name
- modules: the WasmModule inside me, by name
- name: my name, for the errors, or nil for the outermost one
"
Class {
	#name : 'WasmGivenInterface',
	#superclass : 'Object',
	#instVars : [
		'object',
		'functions',
		'interfaces',
		'modules',
		'name'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmGivenInterface class >> named: aString [

	^ self new
		  name: aString;
		  yourself
]

{ #category : 'giving' }
WasmGivenInterface >> at: anInterfaceName at: aName do: aBlock [
	"A function of an interface. The block goes before the object that answers for the interface."

	(self interfaceAt: anInterfaceName) at: aName do: aBlock
]

{ #category : 'giving' }
WasmGivenInterface >> at: anInterfaceName at: aName put: anObject [
	"The same for an interface or a module inside an interface."

	(self interfaceAt: anInterfaceName) at: aName put: anObject
]

{ #category : 'giving' }
WasmGivenInterface >> at: aName do: aBlock [
	"Let the component call the block. It gets one argument for each parameter, and answers the result."

	functions at: aName put: aBlock
]

{ #category : 'giving' }
WasmGivenInterface >> at: aName put: anObject [
	"The object answers for the interface with this name: each function is a message to it. See WasmInterfaceMessage. A component can also ask for a WasmModule."

	(anObject isKindOf: WasmModule) ifTrue: [ ^ modules at: aName put: anObject ].
	(self interfaceAt: aName) object: anObject
]

{ #category : 'looking up' }
WasmGivenInterface >> dropperFor: aResource named: aName [
	"What to evaluate with an object when a component drops it, or nil when nobody asked for it."

	| message |
	functions at: '[resource-drop]' , aName ifPresent: [ :block | ^ block ].
	object ifNil: [ ^ nil ].
	message := WasmInterfaceMessage forEndOf: aName to: object.
	^ message isUnderstood ifTrue: [ message ]
]

{ #category : 'accessing' }
WasmGivenInterface >> fullNameOf: aName [
	"How an error names something inside me."

	^ name ifNil: [ aName ] ifNotNil: [ name , '.' , aName ]
]

{ #category : 'looking up' }
WasmGivenInterface >> functionFor: aFunctionType [
	"The block or the message for the function, or nil when I have none."

	| message |
	functions at: aFunctionType name ifPresent: [ :block | ^ block ].
	object ifNil: [ ^ nil ].
	message := WasmInterfaceMessage for: aFunctionType to: object.
	^ message isUnderstood ifTrue: [ message ]
]

{ #category : 'initialization' }
WasmGivenInterface >> initialize [

	super initialize.
	functions := Dictionary new.
	interfaces := Dictionary new.
	modules := Dictionary new
]

{ #category : 'giving' }
WasmGivenInterface >> interfaceAt: aName [
	"What the component gets for the interface with this name, and nothing yet for a new one."

	^ interfaces at: aName ifAbsentPut: [ WasmGivenInterface named: aName ]
]

{ #category : 'looking up' }
WasmGivenInterface >> interfaceNamed: aName [
	"The one with this name or with the same name without its version, or nil."

	^ self valueNamed: aName in: interfaces
]

{ #category : 'looking up' }
WasmGivenInterface >> moduleNamed: aName [

	^ self valueNamed: aName in: modules
]

{ #category : 'accessing' }
WasmGivenInterface >> name [

	^ name
]

{ #category : 'initialization' }
WasmGivenInterface >> name: aString [

	name := aString
]

{ #category : 'accessing' }
WasmGivenInterface >> object [

	^ object
]

{ #category : 'accessing' }
WasmGivenInterface >> object: anObject [

	object := anObject
]

{ #category : 'private' }
WasmGivenInterface >> valueNamed: aName in: aDictionary [

	^ aDictionary at: aName ifAbsent: [ aDictionary at: (aName copyUpTo: $@) ifAbsent: [ nil ] ]
]
