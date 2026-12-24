"
I own one object of Wasmtime and release it once. After that, and after the image was started again, asking for my address is an error: nobody can use memory that is gone.

An object that nobody closes does not leak: I am its finalizer, and release the native object when the garbage collector finds that nobody uses its owner.

Example:

	| runtime configuration handle |
	runtime := WasmRuntime current.
	configuration := runtime library safeConfiguration.
	handle := runtime own: configuration releasedBy: #wasm_config_delete named: 'configuration' for: Object new.
	handle address.
	handle release

Instance variables:
- runtime: the WasmRuntime that made the object
- address: where the object is, or nil once released
- releaser: the name of the function of C that releases it
- description: what my owner is, for the messages of my errors
"
Class {
	#name : 'WasmHandle',
	#superclass : 'Object',
	#instVars : [
		'runtime',
		'address',
		'releaser',
		'description'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'accessing' }
WasmHandle >> address [
	"The address, or an error when the memory is gone."

	address ifNil: [ WasmClosedError signal: ('This {1} is closed.' format: { description }) ].
	runtime isValid ifFalse: [
		WasmClosedError signal: ('This {1} was made before the image was started again: its memory is gone.' format: { description }) ].
	^ address
]

{ #category : 'finalization' }
WasmHandle >> finalize [
	"My owner was garbage collected, perhaps after it was closed."

	self release
]

{ #category : 'private' }
WasmHandle >> free: anAddress [

	runtime library call: releaser with: { anAddress }
]

{ #category : 'testing' }
WasmHandle >> isOpen [

	^ address isNotNil and: [ runtime isValid ]
]

{ #category : 'releasing' }
WasmHandle >> release [
	"Release the native object, unless it is gone already. It is done where nothing interrupts it, so an object is never half released."

	address ifNil: [ ^ self ].
	runtime isValid ifFalse: [
			address := nil.
			^ self ].
	runtime critical: [
			address ifNotNil: [ :released |
					address := nil.
					self free: released ] ]
]

{ #category : 'accessing' }
WasmHandle >> runtime [

	^ runtime
]

{ #category : 'initialization' }
WasmHandle >> runtime: aRuntime address: anAddress releaser: aName description: aString [

	runtime := aRuntime.
	address := anAddress.
	releaser := aName.
	description := aString
]
