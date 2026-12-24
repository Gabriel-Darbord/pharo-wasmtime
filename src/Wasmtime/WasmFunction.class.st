"
I am a function of a module. I am called like a block. I answer nil for no result, the value for one, and an array for several.

Example:

	| instance add |
	instance := (WasmModule fromText: '(module (func (export ""add"") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add))') instantiate.
	add := instance at: 'add'.
	add value: 40 value: 2. ""42""
	add valueWithArguments: #( 40 2 ). ""42""
	#( 1 2 3 ) inject: 0 into: add ""6""

When the module does something wrong, such as a division by zero, a WasmTrap is signalled.

A function can also be a value, that the module keeps in a table or gives to somebody. #in:type:do: makes one from a block:

	WasmFunction in: WasmStore new type: (WasmFunctionType from: #( i32 ) to: #( i32 )) do: [ :n | n * 2 ]
"
Class {
	#name : 'WasmFunction',
	#superclass : 'WasmExtern',
	#traits : 'TWasmFunction',
	#classTraits : 'TWasmFunction classTrait',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmFunction class >> in: aStore readFrom: anAddress [

	^ self in: aStore native: (anAddress copyFrom: ExternContent + 1 to: ExternSize)
]

{ #category : 'instance creation' }
WasmFunction class >> in: aStore type: aType do: aBlock [
	"A function made from a block, that a module can keep. It stays as long as the store."

	| function library |
	function := WasmHostFunction block: aBlock type: aType.
	function checkBlockFor: 'this function'.
	library := aStore library.
	^ aStore evaluate: [
			  | linker |
			  linker := library call: #wasmtime_linker_new with: { aStore engine address }.
			  [
				  aType withNativeFrom: aStore engine do: [ :nativeType |
						  function
							  defineOn: linker
							  at: ''
							  at: ''
							  nativeType: nativeType
							  in: aStore ].
				  library allocate: ExternSize + 8 during: [ :extern |
						  library call: #wasmtime_linker_get with: {
								  linker.
								  aStore context.
								  (extern + ExternSize).
								  0.
								  (extern + ExternSize).
								  0.
								  extern }.
						  self in: aStore readFrom: extern ] ] ensure: [ library call: #wasmtime_linker_delete with: { linker } ] ]
]

{ #category : 'accessing' }
WasmFunction class >> kind [

	^ 0
]

{ #category : 'accessing' }
WasmFunction >> kindName [

	^ 'function'
]

{ #category : 'evaluating' }
WasmFunction >> numArgs [

	^ self type parameters size
]

{ #category : 'initialization' }
WasmFunction >> store: aStore native: aByteArray [
	"Only the 16 first bytes are mine."

	super store: aStore native: (aByteArray first: 16)
]

{ #category : 'evaluating' }
WasmFunction >> valueWithArguments: aCollection [

	aCollection size = self numArgs ifFalse: [
			WasmArgumentError signal: ('This function has the type {1}, and got {2} arguments.' format: {
						 self type.
						 aCollection size }) ].
	^ (WasmFunctionCall function: self arguments: aCollection) run
]

{ #category : 'private' }
WasmFunction >> writeNativeTo: anAddress offset: anOffset [

	anAddress uint64AtOffset: anOffset put: (native uint64AtOffset: 0).
	anAddress uint64AtOffset: anOffset + 8 put: (native uint64AtOffset: 8)
]
