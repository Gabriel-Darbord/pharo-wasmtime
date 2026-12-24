"
I test what is known of a module before it runs, and how it is kept in a file. Example:

	WasmModuleTest run: #testImportsAndExports
"
Class {
	#name : 'WasmModuleTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Modules',
	#package : 'Wasmtime-Tests',
	#tag : 'Modules'
}

{ #category : 'running' }
WasmModuleTest >> setUp [

	super setUp.
	self needLibrary
]

{ #category : 'tests' }
WasmModuleTest >> testClose [
	"An instance goes on when its module is closed."

	| module instance |
	module := WasmModule fromText: '(module (func (export "one") (result i32) i32.const 1))'.
	instance := module instantiate.
	self assert: module isOpen.
	module close.
	self deny: module isOpen.
	self assert: (instance at: 'one') value equals: 1.
	self should: [ module instantiate ] raise: WasmClosedError
]

{ #category : 'tests' }
WasmModuleTest >> testCompiledFile [
	"What is compiled once is used again without compiling."

	| module file |
	file := FileReference newTempFilePrefix: 'module' suffix: '.cwasm'.
	[
		module := WasmModule fromText: '(module (func (export "one") (result i32) i32.const 1))'.
		module saveCompiledTo: file.
		self assert: ((WasmModule fromCompiledFile: file) instantiate at: 'one') value equals: 1.
		self assert: ((WasmModule fromCompiledBytes: module compiledBytes engine: module engine) instantiate at: 'one') value equals: 1 ]
		ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
WasmModuleTest >> testCompiledFileMustBeCompiled [

	self
		should: [ WasmModule fromCompiledBytes: (WasmModule bytesFromText: '(module)') engine: WasmEngine default ]
		raise: WasmModuleError
]

{ #category : 'tests' }
WasmModuleTest >> testCompiledFileOfAnotherConfiguration [
	"Wasmtime refuses what was compiled with other settings."

	| other bytes |
	other := WasmEngine configuredWith: [ :configuration | configuration isMetered: false ].
	bytes := (WasmModule fromBytes: (WasmModule bytesFromText: '(module)') engine: other) compiledBytes.
	self should: [ WasmModule fromCompiledBytes: bytes engine: WasmEngine default ] raise: WasmModuleError
]

{ #category : 'tests' }
WasmModuleTest >> testFileInTextOrBinaryForm [

	| file |
	file := FileReference newTempFilePrefix: 'module' suffix: '.wat'.
	[
		file writeStreamDo: [ :stream | stream << '(module (func (export "one")))' ].
		self assert: (WasmModule fromFile: file) exports size equals: 1.
		file delete.
		file binaryWriteStreamDo: [ :stream | stream nextPutAll: #[ 0 97 115 109 1 0 0 0 ] ].
		self assertEmpty: (WasmModule fromFile: file) exports ] ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
WasmModuleTest >> testImportsAndExports [

	| module |
	module := WasmModule fromText: '(module
		(import "env" "log" (func (param i32 i64)))
		(memory (export "data") 1 2)
		(func (export "half") (param f64) (result f64) local.get 0 f64.const 2 f64.div))'.
	self assert: (module imports collect: [ :each | each printString ] as: Array) equals: #( 'function env.log (i32 i64) -> ()' ).
	self
		assert: (module exports collect: [ :each | each printString ] as: Array)
		equals: #( 'memory data 1 to: 2 pages' 'function half (f64) -> (f64)' ).
	self assert: (module exportNamed: 'half') type equals: (WasmFunctionType from: #( f64 ) to: #( f64 ))
]

{ #category : 'tests' }
WasmModuleTest >> testInvalidModule [
	"The type of the result is wrong."

	self
		should: [ WasmModule fromText: '(module (func (result i32) i64.const 1))' ]
		raise: WasmModuleError
		whoseDescriptionIncludes: 'type mismatch'
		description: 'It says what is wrong'
]

{ #category : 'tests' }
WasmModuleTest >> testInvalidText [

	self should: [ WasmModule fromText: '(module (func' ] raise: WasmModuleError.
	self should: [ WasmModule fromBytes: #[ 1 2 3 4 5 6 7 8 ] ] raise: WasmModuleError.
	self should: [ WasmModule fromBytes: #[  ] ] raise: WasmModuleError
]

{ #category : 'tests' }
WasmModuleTest >> testValidate [

	| bytes |
	bytes := WasmModule bytesFromText: '(module)'.
	self assert: bytes equals: #[ 0 97 115 109 1 0 0 0 ].
	WasmModule validate: bytes.
	self should: [ WasmModule validate: (bytes copyWith: 77) ] raise: WasmModuleError
]
