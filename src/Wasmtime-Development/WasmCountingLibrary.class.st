"
I am a library that counts the objects of Wasmtime which its functions make and release, to see whether some are left.

Example:

	| library engine |
	library := WasmCountingLibrary on: WasmLibrary find file.
	engine := WasmEngine on: (WasmRuntime on: library) configuration: WasmConfiguration new.
	(WasmModule fromText: '(module)' engine: engine) close.
	library left ""one engine""

Wasmtime writes the trap or the error that ends a call where a function cannot show it. These are counted when they are released only, as #trap and #errorOfCall. The values of components are not counted, because they can hold each other.

Instance variables:
- made, released: a Bag of kinds, such as #module
- errors: the addresses of the errors that functions answered, and that are not released
- makers, releasers, writers: the kind of object for each function that makes or releases one, see the class side
- declarations: what the functions of C answer and take
"
Class {
	#name : 'WasmCountingLibrary',
	#superclass : 'WasmLibrary',
	#instVars : [
		'made',
		'released',
		'errors',
		'makers',
		'releasers',
		'writers',
		'declarations'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'accessing' }
WasmCountingLibrary class >> makers [
	"The functions that answer a new object, or a null address for none."

	^ {
		  (#wasm_engine_new_with_config -> #engine).
		  (#wasmtime_store_new -> #store).
		  (#wasmtime_linker_new -> #linker).
		  (#wasmtime_func_call_async -> #future).
		  (#wasmtime_linker_instantiate_async -> #future).
		  (#wasm_functype_new -> #functionType).
		  (#wasm_globaltype_new -> #globalType).
		  (#wasm_tabletype_new -> #tableType).
		  (#wasmtime_component_linker_new -> #componentLinker).
		  (#wasmtime_component_linker_root -> #linkerInstance).
		  (#wasmtime_component_linker_instantiate_async -> #future).
		  (#wasmtime_component_func_call_async -> #future).
		  (#wasmtime_component_instance_get_export_index -> #exportIndex).
		  (#wasmtime_component_type -> #componentType).
		  (#wasmtime_component_resource_type_clone -> #resourceType).
		  (#wasmtime_component_resource_type_new_host -> #resourceType).
		  (#wasmtime_component_resource_host_new -> #hostResource) } asDictionary
]

{ #category : 'accessing' }
WasmCountingLibrary class >> releasers [

	^ {
		  (#wasm_engine_delete -> #engine).
		  (#wasmtime_store_delete -> #store).
		  (#wasmtime_linker_delete -> #linker).
		  (#wasmtime_call_future_delete -> #future).
		  (#wasm_functype_delete -> #functionType).
		  (#wasm_globaltype_delete -> #globalType).
		  (#wasm_tabletype_delete -> #tableType).
		  (#wasm_memorytype_delete -> #memoryType).
		  (#wasmtime_module_delete -> #module).
		  (#wasm_trap_delete -> #trap).
		  (#wasmtime_component_delete -> #component).
		  (#wasmtime_component_linker_delete -> #componentLinker).
		  (#wasmtime_component_linker_instance_delete -> #linkerInstance).
		  (#wasmtime_component_export_index_delete -> #exportIndex).
		  (#wasmtime_component_type_delete -> #componentType).
		  (#wasmtime_component_resource_type_delete -> #resourceType).
		  (#wasmtime_component_resource_host_delete -> #hostResource) } asDictionary
]

{ #category : 'accessing' }
WasmCountingLibrary class >> writers [
	"The functions that write the address of a new object, and answer an error or nothing."

	^ {
		  (#wasmtime_module_new -> #module).
		  (#wasmtime_module_deserialize -> #module).
		  (#wasmtime_memorytype_new -> #memoryType).
		  (#wasmtime_component_new -> #component).
		  (#wasmtime_component_deserialize -> #component).
		  (#wasmtime_component_linker_instance_add_instance -> #linkerInstance).
		  (#wasmtime_component_resource_any_to_host -> #hostResource) } asDictionary
]

{ #category : 'calling' }
WasmCountingLibrary >> call: aName with: arguments [

	| result |
	result := super call: aName with: arguments.
	makers at: aName ifPresent: [ :kind | result isNull ifFalse: [ made add: kind ] ].
	releasers at: aName ifPresent: [ :kind | released add: kind ].
	aName = #wasmtime_error_delete ifTrue: [ self releaseError: arguments first ].
	(declarations at: aName) first = #error ifTrue: [
			result isNull
				ifFalse: [ self makeError: result ]
				ifTrue: [ writers at: aName ifPresent: [ :kind | made add: kind ] ] ].
	^ result
]

{ #category : 'initialization' }
WasmCountingLibrary >> initialize [

	super initialize.
	made := Bag new.
	released := Bag new.
	errors := Set new.
	makers := self class makers.
	releasers := self class releasers.
	writers := self class writers.
	declarations := WasmFunctionDeclarations all
]

{ #category : 'accessing' }
WasmCountingLibrary >> left [
	"How many objects of each kind were not released, for the kinds that have some."

	| left |
	left := Dictionary new.
	made asSet do: [ :kind |
			| count |
			count := (made occurrencesOf: kind) - (released occurrencesOf: kind).
			count = 0 ifFalse: [ left at: kind put: count ] ].
	^ left
]

{ #category : 'accessing' }
WasmCountingLibrary >> made [

	^ made
]

{ #category : 'private' }
WasmCountingLibrary >> makeError: anAddress [

	made add: #error.
	errors add: anAddress asInteger
]

{ #category : 'private' }
WasmCountingLibrary >> releaseError: anAddress [

	(errors includes: anAddress asInteger) ifFalse: [
			released add: #errorOfCall.
			^ self ].
	errors remove: anAddress asInteger.
	released add: #error
]

{ #category : 'accessing' }
WasmCountingLibrary >> released [

	^ released
]
