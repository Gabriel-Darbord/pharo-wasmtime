"
I am a component that runs. I answer what it exports by name: a WasmComponentFunction, a WasmComponentInterface with several of them, or a WasmResourceClass.

Example:

	| instance |
	instance := (WasmComponent fromText: '(component
		(core module $code (func (export ""next"") (param i32) (result i32) (i32.add (local.get 0) (i32.const 1))))
		(core instance $code (instantiate $code))
		(func (export ""next"") (param ""number"" u32) (result u32) (canon lift (core func $code ""next""))))') instantiate.
	instance names.
	(instance at: 'next') value: 41 ""42""

I live in a WasmStore, which has the limits. After an error in the middle of a call, no component of this store can run again, because nobody knows what the component left half done. Make a new instance then.

Instance variables:
- store: the WasmStore where I live
- component: the WasmComponent
- native: the bytes of my wasmtime_component_instance_t
- nativeAddress: where these bytes are
- droppers: for each WasmWitResource that Pharo gives me, what to evaluate when I drop an object
- root: the WasmComponentInterface of what I export
"
Class {
	#name : 'WasmComponentInstance',
	#superclass : 'Object',
	#instVars : [
		'store',
		'component',
		'native',
		'nativeAddress',
		'droppers',
		'root'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentInstance class >> in: aStore component: aComponent native: aByteArray droppers: aDictionary [

	^ self new
		  store: aStore
		  component: aComponent
		  native: aByteArray
		  droppers: aDictionary;
		  yourself
]

{ #category : 'accessing' }
WasmComponentInstance >> at: aName [
	"What I export under this name: a WasmComponentFunction, a WasmComponentInterface or a WasmResourceClass. The name of an interface can be without its version."

	^ root at: aName
]

{ #category : 'accessing' }
WasmComponentInstance >> at: anInterfaceName at: aName [
	"Something in one of my interfaces."

	^ (self at: anInterfaceName) at: aName
]

{ #category : 'accessing' }
WasmComponentInstance >> at: aName ifAbsent: aBlock [

	^ root at: aName ifAbsent: aBlock
]

{ #category : 'accessing' }
WasmComponentInstance >> component [

	^ component
]

{ #category : 'resources' }
WasmComponentInstance >> dropResource: aHandle [
	"Give the resource to the function that drops it: see WasmComponentBinary."

	(root functionNamed: aHandle type dropName as: (WasmWitFunction dropping: aHandle type)) value: (WasmResource on: aHandle)
]

{ #category : 'private' }
WasmComponentInstance >> indexOf: aName inside: anIndex [
	"The place of an export of C, inside the one of an interface. This one is freed."

	| library index |
	library := store library.
	index := library withCString: aName do: [ :name |
			         library call: #wasmtime_component_instance_get_export_index with: {
					         nativeAddress.
					         store context.
					         anIndex.
					         name.
					         aName utf8Encoded size } ].
	anIndex isNull ifFalse: [ library call: #wasmtime_component_export_index_delete with: { anIndex } ].
	index isNull ifTrue: [ WasmError signal: ('Wasmtime finds no export {1}.' format: { aName }) ].
	^ index
]

{ #category : 'inspecting' }
WasmComponentInstance >> inspectionExports: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Exports'>
	^ component treeOf: component exports on: aBuilder
]

{ #category : 'resources' }
WasmComponentInstance >> interfaceOf: aResource [
	"The interface that has the functions of the resource."

	^ root interfaceOf: aResource
]

{ #category : 'testing' }
WasmComponentInstance >> isUsable [
	"Whether my functions can still be called. After an error in the middle of a call, they cannot."

	^ store isOpen and: [ store components isBroken not ]
]

{ #category : 'accessing' }
WasmComponentInstance >> names [
	"The names of what I export, in the order of the component."

	^ root names
]

{ #category : 'private' }
WasmComponentInstance >> nativeFunctionAt: aPath [
	"The bytes of a wasmtime_component_func_t. The path has the names of the interfaces, and then the one of the function."

	| library |
	library := store library.
	^ store evaluate: [
			  | index |
			  index := aPath inject: ExternalAddress null into: [ :outer :name | self indexOf: name inside: outer ].
			  [
				  library allocate: ComponentFunctionSize during: [ :result |
						  (library test: #wasmtime_component_instance_get_func with: {
								   nativeAddress.
								   store context.
								   index.
								   result }) ifFalse: [ WasmError signal: ('Wasmtime finds no function {1}.' format: { aPath last }) ].
						  result copyFrom: 1 to: ComponentFunctionSize ] ] ensure: [
				  library call: #wasmtime_component_export_index_delete with: { index } ] ]
]

{ #category : 'private' }
WasmComponentInstance >> newTransferFor: aCall [

	^ WasmValueTransfer for: aCall instance: self droppers: droppers
]

{ #category : 'printing' }
WasmComponentInstance >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << (', ' join: self names) << ')'
]

{ #category : 'accessing' }
WasmComponentInstance >> root [
	"What I export, as an interface without a name."

	^ root
]

{ #category : 'accessing' }
WasmComponentInstance >> store [

	^ store
]

{ #category : 'initialization' }
WasmComponentInstance >> store: aStore component: aComponent native: aByteArray droppers: aDictionary [

	store := aStore.
	component := aComponent.
	native := aByteArray.
	nativeAddress := native tfPointerAddress.
	droppers := aDictionary.
	root := WasmComponentInterface in: self items: aComponent exports path: #(  )
]
