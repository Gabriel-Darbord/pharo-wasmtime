"
I make an instance of a component. This is a call as well, because the modules in the component can have a function that runs at the start.

Example, as a WasmComponentLinker does it:

	(WasmComponent fromText: '(component)') instantiate printString ""'a WasmComponentInstance()'""

Instance variables:
- linker: the address of the wasmtime_component_linker_t that has what the component needs
- component: the WasmComponent
- native: the bytes of the new wasmtime_component_instance_t
- droppers: for each WasmWitResource that Pharo gives, what to evaluate when the component drops an object
"
Class {
	#name : 'WasmComponentInstantiation',
	#superclass : 'WasmComponentCall',
	#instVars : [
		'linker',
		'component',
		'native',
		'droppers'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentInstantiation class >> of: aComponent in: aStore linker: anAddress droppers: aDictionary [

	^ self new
		  store: aStore;
		  component: aComponent linker: anAddress droppers: aDictionary;
		  yourself
]

{ #category : 'initialization' }
WasmComponentInstantiation >> component: aComponent linker: anAddress droppers: aDictionary [

	component := aComponent.
	linker := anAddress.
	droppers := aDictionary
]

{ #category : 'private' }
WasmComponentInstantiation >> outcomeFor: aFailure [
	"C has one kind of error for a wrong import and for a limit of the store. Only the text tells them apart."

	^ aFailure asComponentErrorOr: (aFailure isAboutLimit
			   ifTrue: [ WasmLimitError ]
			   ifFalse: [ WasmLinkError ])
]

{ #category : 'private' }
WasmComponentInstantiation >> prepare [

	self newFutureForValues: 0
]

{ #category : 'private' }
WasmComponentInstantiation >> readResult [

	native := future native copyFrom: 1 to: ComponentInstanceSize
]

{ #category : 'private' }
WasmComponentInstantiation >> result [

	^ WasmComponentInstance
		  in: store
		  component: component
		  native: native
		  droppers: droppers
]

{ #category : 'private' }
WasmComponentInstantiation >> start [

	future address: (store library call: #wasmtime_component_linker_instantiate_async with: {
				 linker.
				 store context.
				 component address.
				 future native.
				 (future buffer + 8) })
]
