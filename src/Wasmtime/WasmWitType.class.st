"
I am a type of the values that components take and answer. I turn an object of Pharo into such a value, and a value into an object. The page docs/component-values.md has the table of all types.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""sum"" (func (param ""numbers"" (list u32)) (result u32))))'.
	(component imports at: 'sum') parameterTypes first printString ""'list<u32>'""
"
Class {
	#name : 'WasmWitType',
	#superclass : 'WasmWitItem',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'accessing' }
WasmWitType class >> classOfKind: aNumber [
	"The class for a number of wasmtime_component_valtype_kind_t."

	^ (self kinds at: aNumber + 1 ifAbsent: [ nil ]) ifNil: [
			  WasmModuleError signal:
				  ('This component uses a type of WIT that this library does not know, with the number {1} in Wasmtime.' format: { aNumber }) ]
]

{ #category : 'accessing' }
WasmWitType class >> kinds [
	"In the order of the numbers of C. The three that I do not know are for futures, streams and errors with a context. They belong to the asynchronous part of the component model, which every engine of this library refuses."

	^ { WasmWitBoolean } , (Array new: 8 withAll: WasmWitInteger) , {
		  WasmWitFloat.
		  WasmWitFloat.
		  WasmWitCharacter.
		  WasmWitString.
		  WasmWitList.
		  WasmWitRecord.
		  WasmWitTuple.
		  WasmWitVariant.
		  WasmWitEnum.
		  WasmWitOption.
		  WasmWitResult.
		  WasmWitFlags.
		  WasmWitHandle.
		  WasmWitHandle.
		  nil.
		  nil.
		  nil.
		  WasmWitMap }
]

{ #category : 'reading' }
WasmWitType class >> readFrom: anAddress named: aName with: aReader [

	^ aReader namedTypeAt: anAddress named: aName
]

{ #category : 'reading' }
WasmWitType class >> readFrom: anAddress with: aReader [

	^ self new
]

{ #category : 'reading' }
WasmWitType class >> readKind: aNumber from: anAddress with: aReader [
	"The type with this number of wasmtime_component_valtype_kind_t. The address is that of its details, for the types that have some."

	^ self readFrom: anAddress with: aReader
]

{ #category : 'comparing' }
WasmWitType >> = anObject [

	^ self class = anObject class and: [ self parts = anObject parts ]
]

{ #category : 'converting' }
WasmWitType >> answerFrom: anObject [
	"What a function of Pharo answered, as one of my values."

	^ anObject
]

{ #category : 'linking' }
WasmWitType >> definitionNamed: aName from: aGivenInterface for: aLinker [

	^ nil
]

{ #category : 'running' }
WasmWitType >> externNamed: aName in: anInterface [
	"A type is only a name in an instance, see WasmWitItem>>#isValue."

	^ nil
]

{ #category : 'comparing' }
WasmWitType >> hash [

	^ self class hash bitXor: self parts hash
]

{ #category : 'testing' }
WasmWitType >> includesNil [
	"Whether nil is one of my values."

	^ false
]

{ #category : 'testing' }
WasmWitType >> isDefinedByName [
	"Whether WIT gives a name to such a type."

	^ false
]

{ #category : 'testing' }
WasmWitType >> isType [

	^ true
]

{ #category : 'accessing' }
WasmWitType >> kindName [

	^ 'type'
]

{ #category : 'comparing' }
WasmWitType >> parts [
	"What makes me differ from another type of my class."

	^ #(  )
]

{ #category : 'printing' }
WasmWitType >> printDeclarationOf: aName on: aStream [

	aStream << 'type ' << aName << ' = '.
	self printOn: aStream.
	aStream << ';'
]

{ #category : 'reading' }
WasmWitType >> readAt: anAddress offset: anOffset with: aTransfer [
	"The object of Pharo for the wasmtime_component_val_t at this place. C keeps what it holds."

	^ self readContentAt: anAddress offset: anOffset + ComponentValueContent with: aTransfer
]

{ #category : 'reading' }
WasmWitType >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ self subclassResponsibility
]

{ #category : 'reading' }
WasmWitType >> readList: aSize at: anAddress with: aTransfer [
	"The values that a list holds."

	^ (1 to: aSize) collect: [ :index | self readAt: anAddress offset: index - 1 * ComponentValueSize with: aTransfer ]
]

{ #category : 'private' }
WasmWitType >> refuse: anObject [

	WasmValueError refuse: anObject as: self
]

{ #category : 'converting' }
WasmWitType >> valueFrom: anObject [
	"What a function answered, for the one who called it."

	^ anObject
]

{ #category : 'accessing' }
WasmWitType >> valueKind [
	"My number in wasmtime_component_valkind_t. It is not the same as the one of the type."

	^ self subclassResponsibility
]

{ #category : 'writing' }
WasmWitType >> write: anObject to: anAddress offset: anOffset with: aTransfer [
	"Write a wasmtime_component_val_t for the object, or signal a WasmValueError when it is none of mine. C can free the value at any moment. So the number of the kind is written last when the content is in the value itself, and with WasmValueTransfer>>#startKind:at:offset: when the content is somewhere else."

	self subclassResponsibility
]

{ #category : 'writing' }
WasmWitType >> writeList: aCollection to: anAddress with: aTransfer [
	"The values of a list, one after the other."

	| index |
	index := 0.
	[
		aCollection do: [ :each |
				self
					write: each
					to: anAddress
					offset: index * ComponentValueSize
					with: aTransfer.
				index := index + 1 ] ]
		on: WasmValueError
		do: [ :error | error passFrom: 'element ' , (index + 1) asString ]
]
