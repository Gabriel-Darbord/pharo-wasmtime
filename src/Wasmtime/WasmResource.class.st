"
I stand for something that a component made and keeps, such as an open document. WIT calls it a resource. The component knows what it is, and Pharo only has me to name it.

I answer the methods of the resource by name, and they have the resource as their first argument already. #close lets the component drop it. When nobody in Pharo uses me any more, the garbage collector closes me: the component drops the resource before its next call.

Example, with a resource that is only a number:

	| instance thing |
	instance := (WasmComponent fromText: '(component
		(type $r (resource (rep i32)))
		(core func $new (canon resource.new $r))
		(core module $code
			(import """" ""new"" (func $new (param i32) (result i32)))
			(func (export ""new"") (param i32) (result i32) (call $new (local.get 0)))
			(func (export ""read"") (param i32) (result i32) (local.get 0)))
		(core instance $code (instantiate $code (with """" (instance (export ""new"" (func $new))))))
		(export $thing ""thing"" (type $r))
		(func (export ""[constructor]thing"") (param ""number"" u32) (result (own $thing)) (canon lift (core func $code ""new"")))
		(func (export ""[method]thing.read"") (param ""self"" (borrow $thing)) (result u32) (canon lift (core func $code ""read""))))') instantiate.
	thing := (instance at: 'thing') value: 7.
	(thing at: 'read') value. ""7""
	thing close.
	thing isOpen ""false""

When the component gets me for good, as WIT writes with own, I am closed for Pharo. While a call that is not over uses me, I cannot be closed or given away.

Instance variables:
- handle: the WasmResourceHandle, which is there also after I am collected
"
Class {
	#name : 'WasmResource',
	#superclass : 'Object',
	#instVars : [
		'handle'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmResource class >> in: anInstance type: aResource at: anAddress [
	"I own the wasmtime_component_resource_any_t."

	| resource handle |
	resource := self new.
	handle := WasmResourceHandle new
		          instance: anInstance type: aResource;
		          yourself.
	resource handle: handle.
	anInstance store runtime
		keep: handle
		at: anAddress
		releasedBy: #wasmtime_component_resource_any_delete
		named: 'resource'
		for: resource.
	^ resource
]

{ #category : 'instance creation' }
WasmResource class >> on: aHandle [
	"For a resource that was garbage collected, and is closed now."

	^ self new
		  handle: aHandle;
		  yourself
]

{ #category : 'accessing' }
WasmResource >> at: aName [
	"My method with this name, a WasmComponentFunction that has me as its first argument already."

	^ (self interface functionNamed: '[method]' , self type name , '.' , aName) for: self
]

{ #category : 'releasing' }
WasmResource >> close [
	"Let my component drop me now. To close me again does nothing. When nobody uses me any more, the garbage collector closes me: my component drops me before its next call."

	handle isLent ifTrue: [ WasmError signal: 'This resource is lent to a call that is not over, and cannot be closed.' ].
	handle close
]

{ #category : 'accessing' }
WasmResource >> handle [

	^ handle
]

{ #category : 'initialization' }
WasmResource >> handle: aHandle [

	handle := aHandle
]

{ #category : 'private' }
WasmResource >> interface [

	^ handle instance interfaceOf: self type
]

{ #category : 'testing' }
WasmResource >> isOpen [

	^ handle isOpen
]

{ #category : 'accessing' }
WasmResource >> names [
	"The names of my methods."

	^ self interface methodNamesOf: self type
]

{ #category : 'printing' }
WasmResource >> printOn: aStream [

	aStream << 'a WasmResource('.
	aStream << (self type name ifNil: [ 'without a name' ]).
	self isOpen ifFalse: [ aStream << ', closed' ].
	aStream << ')'
]

{ #category : 'accessing' }
WasmResource >> type [
	"The WasmWitResource."

	^ handle type
]
