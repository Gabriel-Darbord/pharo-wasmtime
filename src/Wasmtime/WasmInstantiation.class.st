"
I make an instance of a module, which runs its start function when it has one.

I am made by WasmImports. Example:

	(WasmModule fromText: '(module)') instantiate

Instance variables:
- linker: the address of the wasmtime_linker_t that knows what the module imports
- module: the WasmModule
- native: the 16 bytes of the wasmtime_instance_t
"
Class {
	#name : 'WasmInstantiation',
	#superclass : 'WasmCall',
	#instVars : [
		'linker',
		'module',
		'native'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmInstantiation class >> of: aModule in: aStore linker: anAddress [

	^ self new
		  store: aStore;
		  module: aModule linker: anAddress;
		  yourself
]

{ #category : 'initialization' }
WasmInstantiation >> module: aModule linker: anAddress [

	module := aModule.
	linker := anAddress
]

{ #category : 'private' }
WasmInstantiation >> outcomeFor: aFailure [
	"C has one kind of error for a wrong import and for a limit of the store. Only the text tells them apart."

	| isLimit |
	isLimit := #( 'exceeds memory limits' 'exceeds table limits' 'resource limit exceeded' ) anySatisfy: [ :each |
		           aFailure message includesSubstring: each ].
	^ store takeException ifNil: [
			  aFailure asErrorOr: (isLimit
					   ifTrue: [ WasmLimitError ]
					   ifFalse: [ WasmLinkError ]) ]
]

{ #category : 'private' }
WasmInstantiation >> readResult [

	native := future buffer copyFrom: 17 to: 16 + InstanceSize
]

{ #category : 'private' }
WasmInstantiation >> result [

	^ WasmInstance in: store module: module native: native
]

{ #category : 'private' }
WasmInstantiation >> start [
	"The memory holds the two addresses of the future, and 16 bytes for the instance."

	| buffer |
	buffer := self newFutureOfSize: InstanceSize.
	future address: (store library call: #wasmtime_linker_instantiate_async with: {
				 linker.
				 store context.
				 module address.
				 (buffer + 16).
				 buffer.
				 (buffer + 8) })
]
