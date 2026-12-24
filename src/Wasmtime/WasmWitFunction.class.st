"
I am the type of a function of a component. It takes values that have a name and a WasmWitType, and answers one value or none.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""add"" (func (param ""a"" u32) (param ""b"" u32) (result u32))))'.
	(component imports at: 'add') parameterNames ""#('a' 'b')""

The functions of a resource are in its interface, with a name that says their role: '[constructor]blob', '[method]blob.write' or '[static]blob.merge'.

Instance variables:
- name: my name in the component
- parameterNames: an array of strings
- parameterTypes: an array of WasmWitType
- resultType: a WasmWitType, or nil for none
"
Class {
	#name : 'WasmWitFunction',
	#superclass : 'WasmWitItem',
	#instVars : [
		'name',
		'parameterNames',
		'parameterTypes',
		'resultType'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitFunction class >> dropping: aResource [
	"The type of a function that only takes a resource, and so drops it."

	^ self named: aResource dropName parameters: { (#resource -> (WasmWitHandle of: aResource isOwned: true)) } result: nil
]

{ #category : 'instance creation' }
WasmWitFunction class >> named: aName parameters: someAssociations result: aTypeOrNil [
	"The associations give the name and the type of each parameter."

	^ self new
		  name: aName parameters: someAssociations result: aTypeOrNil;
		  yourself
]

{ #category : 'reading' }
WasmWitFunction class >> readFrom: anAddress named: aName with: aReader [

	| type |
	type := anAddress pointerAtOffset: 0.
	^ self
		  named: aName
		  parameters:
		  (aReader namedTypesOf: type count: #wasmtime_component_func_type_param_count nth: #wasmtime_component_func_type_param_nth)
		  result: (aReader typeFrom: #wasmtime_component_func_type_result with: { type })
]

{ #category : 'linking' }
WasmWitFunction >> definitionNamed: aName from: aGivenInterface for: aLinker [

	| fullName |
	fullName := aGivenInterface fullNameOf: aName.
	^ (aGivenInterface functionFor: self)
		  ifNil: [
				  aLinker miss: ('{1}: {2}' format: {
							   fullName.
							   self }) ]
		  ifNotNil: [ :block |
				  (WasmComponentHostFunction named: fullName type: self do: block)
					  checkBlock;
					  yourself ]
]

{ #category : 'running' }
WasmWitFunction >> externNamed: aName in: anInterface [

	^ anInterface functionNamed: aName as: self
]

{ #category : 'testing' }
WasmWitFunction >> isConstructor [

	^ name beginsWith: '[constructor]'
]

{ #category : 'testing' }
WasmWitFunction >> isFor: aResource [
	"Whether I am one of the functions of the resource. Its own type is in my first parameter or in my result, but for some it is only in my name."

	^ self isOfResource and: [ self resourceName = aResource name ]
]

{ #category : 'testing' }
WasmWitFunction >> isFunction [

	^ true
]

{ #category : 'testing' }
WasmWitFunction >> isMethod [

	^ name beginsWith: '[method]'
]

{ #category : 'testing' }
WasmWitFunction >> isOfResource [

	^ name beginsWith: '['
]

{ #category : 'testing' }
WasmWitFunction >> isStatic [

	^ name beginsWith: '[static]'
]

{ #category : 'testing' }
WasmWitFunction >> isValue [

	^ true
]

{ #category : 'accessing' }
WasmWitFunction >> kindName [

	^ 'function'
]

{ #category : 'accessing' }
WasmWitFunction >> name [

	^ name
]

{ #category : 'initialization' }
WasmWitFunction >> name: aName parameters: someAssociations result: aTypeOrNil [

	name := aName.
	parameterNames := someAssociations collect: [ :each | each key asString ].
	parameterTypes := someAssociations collect: [ :each | each value ].
	resultType := aTypeOrNil
]

{ #category : 'accessing' }
WasmWitFunction >> parameterNames [

	^ parameterNames
]

{ #category : 'accessing' }
WasmWitFunction >> parameterTypes [

	^ parameterTypes
]

{ #category : 'printing' }
WasmWitFunction >> printDeclarationOf: aName on: aStream [
	"In WIT a constructor has no result, and a method has the resource as a parameter that is not written."

	self isConstructor
		ifTrue: [
				aStream << 'constructor'.
				self printParametersFrom: 1 on: aStream ]
		ifFalse: [
				aStream << aName << ': '.
				self isStatic ifTrue: [ aStream << 'static ' ].
				aStream << 'func'.
				self
					printParametersFrom: (self isMethod
							 ifTrue: [ 2 ]
							 ifFalse: [ 1 ])
					on: aStream.
				self printResultOn: aStream ].
	aStream << ';'
]

{ #category : 'printing' }
WasmWitFunction >> printOn: aStream [
	"Such as: func(a: u32, b: u32) -> u32"

	aStream << 'func'.
	self
		printParametersFrom: 1 on: aStream;
		printResultOn: aStream
]

{ #category : 'printing' }
WasmWitFunction >> printParametersFrom: aNumber on: aStream [

	aStream << '('.
	aNumber to: parameterNames size do: [ :index |
			index > aNumber ifTrue: [ aStream << ', ' ].
			aStream << (parameterNames at: index) << ': '.
			aStream print: (parameterTypes at: index) ].
	aStream << ')'
]

{ #category : 'printing' }
WasmWitFunction >> printResultOn: aStream [

	resultType ifNotNil: [
			aStream << ' -> '.
			aStream print: resultType ]
]

{ #category : 'values' }
WasmWitFunction >> readArgumentsAt: anAddress with: aTransfer [
	"What a component gives to a function of Pharo."

	^ parameterTypes withIndexCollect: [ :type :index |
		  type readAt: anAddress offset: index - 1 * ComponentValueSize with: aTransfer ]
]

{ #category : 'accessing' }
WasmWitFunction >> resourceName [
	"The resource that I belong to, or nil."

	^ self isOfResource ifTrue: [ (name copyAfter: $]) copyUpTo: $. ]
]

{ #category : 'accessing' }
WasmWitFunction >> resultType [

	^ resultType
]

{ #category : 'accessing' }
WasmWitFunction >> shortName [
	"My name without the resource that I belong to: 'write' for '[method]blob.write'."

	self isConstructor ifTrue: [ ^ 'constructor' ].
	^ self isOfResource
		  ifTrue: [ name copyAfter: $. ]
		  ifFalse: [ name ]
]

{ #category : 'values' }
WasmWitFunction >> writeArguments: aCollection in: aFuture with: aTransfer [
	"The arguments are the first values of the call. An error says which one is wrong."

	aCollection withIndexDo: [ :each :index |
			[
				(parameterTypes at: index)
					write: each
					to: (aFuture valueAt: index - 1)
					offset: 0
					with: aTransfer ]
				on: WasmValueError
				do: [ :error |
						error passFrom: ('argument {1} ({2})' format: {
									 index.
									 (parameterNames at: index) }) ] ]
]
