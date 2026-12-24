"
I am a library that counts the objects of Wasmtime which its functions make and release, to see whether some are left.

Example:

	| library engine |
	library := WasmCountingLibrary on: WasmLibrary find file.
	engine := WasmEngine on: (WasmRuntime on: library) configuration: WasmConfiguration new.
	(WasmModule fromText: '(module)' engine: engine) close.
	library left ""one engine""

Wasmtime writes the trap or the error that ends a call where a function cannot show it. These are counted when they are released only, as #trap and #errorOfCall.

Instance variables:
- made, released: a Bag of kinds, such as #module
- errors: the addresses of the errors that functions answered, and that are not released
"
Class {
	#name : 'WasmCountingLibrary',
	#superclass : 'WasmLibrary',
	#instVars : [
		'made',
		'released',
		'errors'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'accessing' }
WasmCountingLibrary class >> makers [
	"The functions that answer a new object."

	^ {
		  (#wasm_engine_new_with_config -> #engine).
		  (#wasmtime_store_new -> #store).
		  (#wasmtime_linker_new -> #linker).
		  (#wasmtime_func_call_async -> #future).
		  (#wasmtime_linker_instantiate_async -> #future).
		  (#wasm_functype_new -> #functionType).
		  (#wasm_globaltype_new -> #globalType).
		  (#wasm_tabletype_new -> #tableType) } asDictionary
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
		  (#wasm_trap_delete -> #trap) } asDictionary
]

{ #category : 'accessing' }
WasmCountingLibrary class >> writers [
	"The functions that write the address of a new object, and answer an error or nothing."

	^ {
		  (#wasmtime_module_new -> #module).
		  (#wasmtime_module_deserialize -> #module).
		  (#wasmtime_memorytype_new -> #memoryType) } asDictionary
]

{ #category : 'calling' }
WasmCountingLibrary >> call: aName with: arguments [

	| result |
	result := super call: aName with: arguments.
	self class makers at: aName ifPresent: [ :kind | made add: kind ].
	self class releasers at: aName ifPresent: [ :kind | released add: kind ].
	aName = #wasmtime_error_delete ifTrue: [ self releaseError: arguments first ].
	(WasmFunctionDeclarations at: aName) first = #error ifTrue: [
			result isNull
				ifFalse: [ self makeError: result ]
				ifTrue: [ self class writers at: aName ifPresent: [ :kind | made add: kind ] ] ].
	^ result
]

{ #category : 'initialization' }
WasmCountingLibrary >> initialize [

	super initialize.
	made := Bag new.
	released := Bag new.
	errors := Set new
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
