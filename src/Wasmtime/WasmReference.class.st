"
I am a reference to an object that a module made and keeps in its own way: a struct, an array or an exception. Pharo can hold it and give it back. Wasmtime keeps the object as long as I exist.

Example:

	| instance |
	instance := (WasmModule fromText: '(module
		(type $point (struct (field i32) (field i32)))
		(func (export ""new"") (result anyref) (struct.new $point (i32.const 3) (i32.const 4)))
		(func (export ""x"") (param anyref) (result i32) (struct.get $point 0 (ref.cast (ref $point) (local.get 0)))))') instantiate.
	(instance at: 'x') value: (instance at: 'new') value ""3""

Instance variables:
- store: the WasmStore of the object
- handle: the wasmtime_val_t of C, in memory of its own
"
Class {
	#name : 'WasmReference',
	#superclass : 'Object',
	#instVars : [
		'store',
		'handle'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmReference class >> in: aStore readFrom: anAddress [
	"Keep what a wasmtime_val_t refers to. The value itself stays as it is."

	^ self new
		  store: aStore readFrom: anAddress;
		  yourself
]

{ #category : 'testing' }
WasmReference >> checkStore: aStore [
	"Wasmtime ends the VM when it gets a reference of another store."

	store == aStore ifFalse: [
		WasmWrongStoreError signal: 'This reference belongs to another store. What is used together must live in one store.' ]
]

{ #category : 'private' }
WasmReference >> copyTo: anAddress [
	"Fill a wasmtime_val_t."

	store library call: #wasmtime_val_clone with: {
			handle address.
			anAddress }
]

{ #category : 'private' }
WasmReference >> exceptionValues [
	"What an exception of a module carries. I am sent where C can be used."

	| library exception |
	library := store library.
	exception := handle address + ValueContent.
	^ (1 to: (library call: #wasmtime_exnref_field_count with: {
				    store context.
				    exception })) collect: [ :index |
			  library allocate: ValueSize during: [ :value |
					  library check: #wasmtime_exnref_field with: {
							  store context.
							  exception.
							  (index - 1).
							  value }.
					  [ WasmValueType readValueAt: value offset: 0 in: store ] ensure: [ library call: #wasmtime_val_unroot with: { value } ] ] ]
]

{ #category : 'private' }
WasmReference >> is: aName [

	^ self valueKind = 7 and: [
			  store evaluate: [
					  store library test: aName with: {
							  store context.
							  (handle address + ValueContent) } ] ]
]

{ #category : 'testing' }
WasmReference >> isArray [

	^ self is: #wasmtime_anyref_is_array
]

{ #category : 'testing' }
WasmReference >> isException [

	^ self valueKind = 8
]

{ #category : 'testing' }
WasmReference >> isStruct [

	^ self is: #wasmtime_anyref_is_struct
]

{ #category : 'accessing' }
WasmReference >> store [

	^ store
]

{ #category : 'initialization' }
WasmReference >> store: aStore readFrom: anAddress [

	| cell |
	store := aStore.
	cell := ExternalAddress allocate: ValueSize.
	store library call: #wasmtime_val_clone with: {
			anAddress.
			cell }.
	handle := store runtime
		          keep: WasmReferenceHandle new
		          at: cell
		          releasedBy: #wasmtime_val_unroot
		          named: 'reference'
		          for: self
]

{ #category : 'private' }
WasmReference >> valueKind [
	"The number of WASMTIME_ANYREF and the others."

	^ handle address uint8AtOffset: 0
]

{ #category : 'accessing' }
WasmReference >> values [
	"What an exception of a module carries."

	self isException ifFalse: [ ^ #(  ) ].
	^ store evaluate: [ self exceptionValues ]
]
