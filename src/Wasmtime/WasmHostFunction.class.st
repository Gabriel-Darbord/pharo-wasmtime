"
I am a function of Pharo that a module can call: a block with a type.

The block gets one argument for each parameter. For no result its answer is ignored, for one result it answers it, and for several an array of them.

Example, as WasmImports makes it:

	WasmHostFunction block: [ :a :b | a max: b ] type: (WasmFunctionType from: #( i32 i32 ) to: #( i32 ))

Instance variables:
- block: what to evaluate
- type: the WasmFunctionType, or nil until the module that imports me tells it
"
Class {
	#name : 'WasmHostFunction',
	#superclass : 'Object',
	#instVars : [
		'block',
		'type'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmHostFunction class >> block: aBlock type: aTypeOrNil [

	^ self new
		  block: aBlock type: aTypeOrNil;
		  yourself
]

{ #category : 'accessing' }
WasmHostFunction >> argumentCount [
	"How many arguments the block gets."

	^ type parameters size
]

{ #category : 'converting' }
WasmHostFunction >> as: anImport [
	"Me with the type that a module asks for. It is known before the module runs whether the block fits."

	self checkTypeOf: anImport.
	^ (self class block: block type: anImport type)
		  checkBlockFor: anImport fullName;
		  yourself
]

{ #category : 'initialization' }
WasmHostFunction >> block: aBlock type: aTypeOrNil [

	block := aBlock.
	type := aTypeOrNil
]

{ #category : 'private' }
WasmHostFunction >> checkBlockFor: aName [

	block numArgs = self argumentCount ifFalse: [
			WasmLinkError signal: ('The block for {1} takes {2} arguments, and the type {3} gives it {4}.' format: {
						 aName.
						 block numArgs.
						 type.
						 self argumentCount }) ]
]

{ #category : 'private' }
WasmHostFunction >> checkTypeOf: anImport [
	"C gives me the values that the type of the import says, and I read those that my type says. So they must be the same."

	anImport type kindName = 'function' ifFalse: [
			WasmLinkError signal: ('The module needs a {1} as {2}, and got a function.' format: {
						 anImport type kindName.
						 anImport fullName }) ].
	(type isNil or: [ type = anImport type ]) ifFalse: [
			WasmLinkError signal: ('The module needs {1} as {2}, and got a function of the type {3}.' format: {
						 anImport type.
						 anImport fullName.
						 type }) ]
]

{ #category : 'linking' }
WasmHostFunction >> defineOn: aLinker at: aModuleName at: aName nativeType: aFunctionType in: aStore [
	"The linker keeps the address of the callback, and the ticket that finds me."

	| library |
	library := aStore library.
	library withCString: aModuleName do: [ :moduleName |
			library withCString: aName do: [ :name |
					library check: #wasmtime_linker_define_async_func with: {
							aLinker.
							moduleName.
							aModuleName utf8Encoded size.
							name.
							aName utf8Encoded size.
							aFunctionType.
							(aStore runtime callbackNamed: #call).
							(aStore addHostFunction: self).
							ExternalAddress null } ] ]
]

{ #category : 'values' }
WasmHostFunction >> readArgumentsAt: anAddress caller: aCaller in: aStore [
	"What the block gets. C keeps the values, and frees them. The caller is a wasmtime_caller_t, for my subclass."

	^ type
		  read: type parameters size
		  valuesAt: anAddress
		  offset: 0
		  in: aStore
]

{ #category : 'accessing' }
WasmHostFunction >> type [

	^ type
]

{ #category : 'evaluating' }
WasmHostFunction >> valueWithArguments: aCollection [

	^ block valueWithArguments: aCollection
]

{ #category : 'values' }
WasmHostFunction >> writeResult: anObject to: anAddress in: aStore [

	type writeResult: anObject to: anAddress in: aStore
]
