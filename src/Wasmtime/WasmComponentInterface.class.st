"
I am an interface that an instance of a component exports: some functions and resources under one name.

Example:

	| instance |
	instance := (WasmComponent fromText: '(component
		(core module $code (func (export ""seven"") (result i32) i32.const 7))
		(core instance $code (instantiate $code))
		(func $seven (result u32) (canon lift (core func $code ""seven"")))
		(instance $numbers (export ""seven"" (func $seven)))
		(export ""my:app/numbers@1.0.0"" (instance $numbers)))') instantiate.
	((instance at: 'my:app/numbers') at: 'seven') value ""7""

The version of a name can be left out when there is one version only.

Instance variables:
- instance: the WasmComponentInstance
- items: what I have, an OrderedDictionary of WasmWitItem by name
- path: the names that lead to me from the instance, none for what the instance itself exports
- externs: what I answered before, by name
"
Class {
	#name : 'WasmComponentInterface',
	#superclass : 'Object',
	#instVars : [
		'instance',
		'items',
		'path',
		'externs'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentInterface class >> in: anInstance items: aDictionary path: someNames [

	^ self new
		  instance: anInstance items: aDictionary path: someNames;
		  yourself
]

{ #category : 'accessing' }
WasmComponentInterface >> at: aName [

	^ self at: aName ifAbsent: [
			  WasmArgumentError signal: ('{1} exports no function, resource or interface named {2}. It exports: {3}.' format: {
						   (path ifEmpty: [ 'This component' ] ifNotEmpty: [ path last ]).
						   aName.
						   (self names ifEmpty: [ 'none' ] ifNotEmpty: [ :names | ', ' join: names ]) }) ]
]

{ #category : 'accessing' }
WasmComponentInterface >> at: aName ifAbsent: aBlock [

	| name |
	name := self fullNameOf: aName.
	^ externs at: name ifAbsent: [
			  | item |
			  item := items at: name ifAbsent: [ ^ aBlock value ].
			  item isValue ifFalse: [ ^ aBlock value ].
			  externs at: name put: (item externNamed: name in: self) ]
]

{ #category : 'private' }
WasmComponentInterface >> fullNameOf: aName [
	"The name with its version, when there is only one that it can stand for."

	| names |
	(items includesKey: aName) ifTrue: [ ^ aName ].
	names := items keys select: [ :each | (each copyUpTo: $@) = aName ].
	^ names size = 1
		  ifTrue: [ names first ]
		  ifFalse: [ aName ]
]

{ #category : 'accessing' }
WasmComponentInterface >> functionNamed: aName [

	^ self functionNamed: aName as: (items at: aName ifAbsent: [ ^ self at: aName ])
]

{ #category : 'accessing' }
WasmComponentInterface >> functionNamed: aName as: aFunctionType [

	^ externs
		  at: aName
		  ifAbsentPut: [
		  WasmComponentFunction in: instance type: aFunctionType native: (instance nativeFunctionAt: (path copyWith: aName)) ]
]

{ #category : 'accessing' }
WasmComponentInterface >> functionsOf: aResource [
	"The type decides and not the name: another interface can have another resource with the same name."

	| name |
	name := self nameOf: aResource ifAbsent: [ ^ #(  ) ].
	^ items values select: [ :each | each isFunction and: [ each resourceName = name ] ]
]

{ #category : 'accessing' }
WasmComponentInterface >> instance [

	^ instance
]

{ #category : 'initialization' }
WasmComponentInterface >> instance: anInstance items: aDictionary path: someNames [

	instance := anInstance.
	items := aDictionary.
	path := someNames.
	externs := Dictionary new
]

{ #category : 'accessing' }
WasmComponentInterface >> interfaceNamed: aName [

	^ self class in: instance items: (items at: aName) items path: (path copyWith: aName)
]

{ #category : 'accessing' }
WasmComponentInterface >> interfaceOf: aResource [
	"The one that has functions for the resource, me or one inside me. Me when there is none."

	(self methodNamesOf: aResource) ifNotEmpty: [ ^ self ].
	items keysAndValuesDo: [ :name :item |
			item items ifNotEmpty: [
					| interface |
					interface := (self at: name) interfaceOf: aResource.
					(interface methodNamesOf: aResource) ifNotEmpty: [ ^ interface ] ] ]
]

{ #category : 'accessing' }
WasmComponentInterface >> methodNamed: aName of: aResource [

	^ self functionNamed: '[method]' , (self nameOf: aResource) , '.' , aName
]

{ #category : 'accessing' }
WasmComponentInterface >> methodNamesOf: aResource [

	^ (self functionsOf: aResource) select: [ :each | each isMethod ] thenCollect: [ :each | each shortName ]
]

{ #category : 'accessing' }
WasmComponentInterface >> nameOf: aResource [

	^ self nameOf: aResource ifAbsent: [ aResource name ]
]

{ #category : 'accessing' }
WasmComponentInterface >> nameOf: aResource ifAbsent: aBlock [
	"The resource can have another name here than in the interface that defines it."

	^ items keys detect: [ :each | (items at: each) == aResource ] ifNone: aBlock
]

{ #category : 'accessing' }
WasmComponentInterface >> names [
	"The names of my functions, resources and interfaces. A resource has its functions, and types are only names."

	^ items associations
		  select: [ :each | each value isValue and: [ (each value isFunction and: [ each value isOfResource ]) not ] ]
		  thenCollect: [ :each | each key ]
]

{ #category : 'printing' }
WasmComponentInterface >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << (', ' join: self names) << ')'
]

{ #category : 'accessing' }
WasmComponentInterface >> resourceNamed: aName [

	^ WasmResourceClass in: self type: (items at: aName)
]
