"
I am a global variable of a module.

Example:

	| counter |
	counter := ((WasmModule fromText: '(module (global (export ""counter"") (mut i32) (i32.const 5)))') instantiate) at: 'counter'.
	counter value: counter value + 1.
	counter value ""6""

The module can have made it a constant. To change it then signals a WasmError.
"
Class {
	#name : 'WasmGlobal',
	#superclass : 'WasmExtern',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmGlobal class >> in: aStore type: aType value: anObject [
	"A new global variable, to give to modules. The type is a WasmGlobalType."

	| library |
	library := aStore library.
	^ aStore evaluate: [
			  library allocate: ValueSize + GlobalSize during: [ :native |
					  [
						  aType content
							  write: anObject
							  to: native
							  offset: 0
							  in: aStore.
						  aType withNativeFrom: aStore engine do: [ :nativeType |
								  library check: #wasmtime_global_new with: {
										  aStore context.
										  nativeType.
										  native.
										  (native + ValueSize) } ] ] ensure: [ library call: #wasmtime_val_unroot with: { native } ].
					  self in: aStore native: (native copyFrom: ValueSize + 1 to: ValueSize + GlobalSize) ] ]
]

{ #category : 'accessing' }
WasmGlobal class >> kind [

	^ 1
]

{ #category : 'accessing' }
WasmGlobal >> kindName [

	^ 'global'
]

{ #category : 'evaluating' }
WasmGlobal >> value [

	^ self valueFrom: [ :address | WasmValueType readValueAt: address offset: 0 in: store ]
]

{ #category : 'accessing' }
WasmGlobal >> value: anObject [

	| content |
	content := self type content.
	store evaluate: [
			store library allocate: ValueSize during: [ :value |
					[
						content
							write: anObject
							to: value
							offset: 0
							in: store.
						store library check: #wasmtime_global_set with: {
								store context.
								nativeAddress.
								value } ] ensure: [ store library call: #wasmtime_val_unroot with: { value } ] ] ]
]

{ #category : 'private' }
WasmGlobal >> valueFrom: aBlock [
	"The block gets the address of a wasmtime_val_t with my value. It is freed afterwards."

	^ store evaluate: [
			  store library allocate: ValueSize during: [ :result |
					  store library call: #wasmtime_global_get with: {
							  store context.
							  nativeAddress.
							  result }.
					  [ aBlock value: result ] ensure: [ store library call: #wasmtime_val_unroot with: { result } ] ] ]
]
