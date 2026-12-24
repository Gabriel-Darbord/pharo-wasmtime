"
I am a function of a component that runs. I am called like a block, and the table in docs/component-values.md says which object of Pharo stands for each type of WIT.

Example:

	| instance add |
	instance := (WasmComponent fromText: '(component
		(core module $code (func (export ""add"") (param i32 i32) (result i32) (i32.add (local.get 0) (local.get 1))))
		(core instance $code (instantiate $code))
		(func (export ""add"") (param ""a"" u32) (param ""b"" u32) (result u32) (canon lift (core func $code ""add""))))') instantiate.
	add := instance at: 'add'.
	add type printString ""'func(a: u32, b: u32) -> u32'""

A function with a result of WIT answers the value when all went well, and signals a WasmResultError otherwise.

Instance variables:
- instance: the WasmComponentInstance
- type: the WasmWitFunction
- native: the bytes of my wasmtime_component_func_t
- receiver: the WasmResource whose method I am, or nil
"
Class {
	#name : 'WasmComponentFunction',
	#superclass : 'Object',
	#traits : 'TWasmFunction',
	#classTraits : 'TWasmFunction classTrait',
	#instVars : [
		'instance',
		'type',
		'native',
		'receiver'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentFunction class >> in: anInstance type: aFunctionType native: aByteArray [

	^ self new
		  instance: anInstance type: aFunctionType native: aByteArray;
		  yourself
]

{ #category : 'converting' }
WasmComponentFunction >> for: aResource [
	"Me as a method of the resource, which is always my first argument."

	^ self copy
		  receiver: aResource;
		  yourself
]

{ #category : 'accessing' }
WasmComponentFunction >> instance [

	^ instance
]

{ #category : 'initialization' }
WasmComponentFunction >> instance: anInstance type: aFunctionType native: aByteArray [

	instance := anInstance.
	type := aFunctionType.
	native := aByteArray
]

{ #category : 'accessing' }
WasmComponentFunction >> numArgs [

	^ type parameterTypes size - (receiver ifNil: [ 0 ] ifNotNil: [ 1 ])
]

{ #category : 'printing' }
WasmComponentFunction >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << type name << ': '.
	aStream print: type.
	aStream << ')'
]

{ #category : 'initialization' }
WasmComponentFunction >> receiver: aResource [

	receiver := aResource
]

{ #category : 'accessing' }
WasmComponentFunction >> store [

	^ instance store
]

{ #category : 'accessing' }
WasmComponentFunction >> type [
	"The WasmWitFunction."

	^ type
]

{ #category : 'evaluating' }
WasmComponentFunction >> valueWithArguments: aCollection [

	aCollection size = self numArgs ifFalse: [
			WasmArgumentError signal: ('This function has the type {1}, and got {2} arguments.' format: {
						 type.
						 aCollection size }) ].
	^ (WasmComponentFunctionCall function: self arguments: (receiver ifNil: [ aCollection ] ifNotNil: [ { receiver } , aCollection ]))
		  run
]

{ #category : 'private' }
WasmComponentFunction >> writeNativeTo: anAddress [

	0 to: ComponentFunctionSize - 8 by: 8 do: [ :offset | anAddress uint64AtOffset: offset put: (native uint64AtOffset: offset) ]
]
