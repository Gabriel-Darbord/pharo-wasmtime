"
I test the types of values, functions, memories, tables and globals. Example:

	WasmTypeTest run: #testUnknownName
"
Class {
	#name : 'WasmTypeTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Modules',
	#package : 'Wasmtime-Tests',
	#tag : 'Modules'
}

{ #category : 'tests' }
WasmTypeTest >> testFunction [

	| type |
	type := WasmFunctionType from: #( i32 externref ) to: #( f32 v128 ).
	self assert: type printString equals: '(i32 externref) -> (f32 v128)'.
	self assert: (self typeOf: '(func (export "f") (param i32 externref) (result f32 v128) unreachable)') equals: type.
	self deny: type equals: (WasmFunctionType from: #( i32 ) to: #( f32 v128 ))
]

{ #category : 'tests' }
WasmTypeTest >> testGlobal [

	self assert: (self typeOf: '(global (export "g") (mut i64) (i64.const 1))') equals: (WasmGlobalType of: #i64 isMutable: true).
	self assert: (self typeOf: '(global (export "g") f32 (f32.const 1))') equals: (WasmGlobalType of: #f32 isMutable: false)
]

{ #category : 'tests' }
WasmTypeTest >> testMemory [

	| type |
	type := self typeOf: '(memory (export "m") 1 3)'.
	self assert: type minimum equals: 1.
	self assert: type maximum equals: 3.
	self deny: type is64.
	type := self typeOf: '(memory (export "m") i64 2)'.
	self assert: type minimum equals: 2.
	self assert: type maximum isNil.
	self assert: type is64
]

{ #category : 'tests' }
WasmTypeTest >> testTable [

	| type |
	type := self typeOf: '(table (export "t") 4 10 externref)'.
	self assert: type element equals: #externref asWasmValueType.
	self assert: type minimum equals: 4.
	self assert: type maximum equals: 10
]

{ #category : 'tests' }
WasmTypeTest >> testUnknownName [

	self
		should: [ #i31 asWasmValueType ]
		raise: WasmArgumentError
		whoseDescriptionIncludes: 'externref'
		description: 'It names those that exist'
]

{ #category : 'private' }
WasmTypeTest >> typeOf: aField [
	"The type of the one thing that a module exports. Wasmtime tells it."

	self needLibrary.
	^ (WasmModule fromText: '(module ' , aField , ')') exports first type
]
