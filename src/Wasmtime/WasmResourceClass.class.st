"
I am a kind of resource that a component exports. I am for its resources what a class is for its instances: called like a block, I make a new one, with the function that WIT calls the constructor. #at: answers a static function.

Example, where a resource is only a number:

	| instance |
	instance := (WasmComponent fromText: '(component
		(type $r (resource (rep i32)))
		(core func $new (canon resource.new $r))
		(core module $code
			(import """" ""new"" (func $new (param i32) (result i32)))
			(func (export ""new"") (param i32) (result i32) (call $new (local.get 0))))
		(core instance $code (instantiate $code (with """" (instance (export ""new"" (func $new))))))
		(export $thing ""thing"" (type $r))
		(func (export ""[constructor]thing"") (param ""number"" u32) (result (own $thing)) (canon lift (core func $code ""new""))))') instantiate.
	((instance at: 'thing') value: 7) printString ""'a WasmResource(thing)'""

Instance variables:
- interface: the WasmComponentInterface that has my functions
- type: the WasmWitResource
"
Class {
	#name : 'WasmResourceClass',
	#superclass : 'Object',
	#traits : 'TWasmFunction',
	#classTraits : 'TWasmFunction classTrait',
	#instVars : [
		'interface',
		'type'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmResourceClass class >> in: anInterface type: aResource [

	^ self new
		  interface: anInterface type: aResource;
		  yourself
]

{ #category : 'accessing' }
WasmResourceClass >> at: aName [
	"The function with this name that belongs to me, and not to one resource. WIT calls it static."

	^ interface functionNamed: '[static]' , (interface nameOf: type) , '.' , aName
]

{ #category : 'initialization' }
WasmResourceClass >> interface: anInterface type: aResource [

	interface := anInterface.
	type := aResource
]

{ #category : 'accessing' }
WasmResourceClass >> maker [
	"The function that makes a resource."

	^ interface functionNamed: '[constructor]' , (interface nameOf: type)
]

{ #category : 'accessing' }
WasmResourceClass >> names [
	"The names of the functions that #at: gives."

	^ (interface functionsOf: type) select: [ :each | each isStatic ] thenCollect: [ :each | each shortName ]
]

{ #category : 'accessing' }
WasmResourceClass >> numArgs [

	^ self maker numArgs
]

{ #category : 'printing' }
WasmResourceClass >> printOn: aStream [

	aStream << 'a WasmResourceClass(' << type name << ')'
]

{ #category : 'accessing' }
WasmResourceClass >> type [

	^ type
]

{ #category : 'evaluating' }
WasmResourceClass >> valueWithArguments: aCollection [
	"A new WasmResource."

	^ self maker valueWithArguments: aCollection
]
