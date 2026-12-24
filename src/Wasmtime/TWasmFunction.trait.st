"
I let the functions of modules and of components be called like blocks. A class that uses me says how many arguments its functions take, with #numArgs, and calls them with #valueWithArguments:.
Example:
	| instance add |
	instance := (WasmModule fromText: '(module (func (export ""add"") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add))') instantiate.
	add := instance at: 'add'.
	add value: 40 value: 2. ""42""
	#( 1 2 3 ) inject: 0 into: add ""6""
"
Trait {
	#name : 'TWasmFunction',
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'evaluating' }
TWasmFunction >> cull: anObject [
	"Like a block, I ignore what I do not take."

	^ self valueWithArguments: ({ anObject } first: (self numArgs min: 1))
]

{ #category : 'evaluating' }
TWasmFunction >> cull: first cull: second [

	^ self valueWithArguments: ({
			   first.
			   second } first: (self numArgs min: 2))
]

{ #category : 'accessing' }
TWasmFunction >> numArgs [

	^ self explicitRequirement
]

{ #category : 'evaluating' }
TWasmFunction >> value [

	^ self valueWithArguments: #(  )
]

{ #category : 'evaluating' }
TWasmFunction >> value: anObject [

	^ self valueWithArguments: { anObject }
]

{ #category : 'evaluating' }
TWasmFunction >> value: first value: second [

	^ self valueWithArguments: {
			  first.
			  second }
]

{ #category : 'evaluating' }
TWasmFunction >> value: first value: second value: third [

	^ self valueWithArguments: {
			  first.
			  second.
			  third }
]

{ #category : 'evaluating' }
TWasmFunction >> value: first value: second value: third value: fourth [

	^ self valueWithArguments: {
			  first.
			  second.
			  third.
			  fourth }
]

{ #category : 'evaluating' }
TWasmFunction >> valueWithArguments: aCollection [

	^ self explicitRequirement
]
