"
I test what belongs to which store, and what is left after a store is closed. Example:

	WasmStoreTest run: #testFunctionOfAnotherStore
"
Class {
	#name : 'WasmStoreTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'module'
	],
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'running' }
WasmStoreTest >> setUp [

	super setUp.
	self needLibrary.
	module := WasmModule fromText: '(module
		(func (export "same") (param funcref) (result funcref) local.get 0)
		(table (export "table") 1 funcref)
		(memory (export "memory") 1)
		(global (export "global") (mut funcref) (ref.null func)))'
]

{ #category : 'tests' }
WasmStoreTest >> testClose [
	"What lived in a closed store says so, and does not reach into freed memory."

	| instance function memory |
	instance := module instantiate.
	function := instance at: 'same'.
	memory := instance at: 'memory'.
	self assert: instance store isOpen.
	instance store close.
	self deny: instance store isOpen.
	self should: [ function value: nil ] raise: WasmClosedError.
	self should: [ memory byteSize ] raise: WasmClosedError.
	self should: [ instance at: 'table' ] raise: WasmClosedError.
	self should: [ module instantiateIn: instance store ] raise: WasmClosedError.
	instance store close
]

{ #category : 'tests' }
WasmStoreTest >> testCloseDuringACall [

	| instance |
	instance := (WasmModule fromText: '(module (import "env" "f" (func $f)) (func (export "run") call $f))') instantiateWith: [ :given |
		            given at: 'env' at: 'f' do: [ instance store close ] ].
	self should: [ (instance at: 'run') value ] raise: WasmError.
	self assert: instance store isOpen
]

{ #category : 'tests' }
WasmStoreTest >> testExternsKeepTheStore [
	"A function works although nobody holds its instance, its store and its module."

	| function |
	function := (WasmModule fromText: '(module (func (export "one") (result i32) i32.const 1))') instantiate at: 'one'.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	self assert: function value equals: 1
]

{ #category : 'tests' }
WasmStoreTest >> testFunctionOfAnotherStore [
	"Wasmtime would end the VM for some of these."

	| mine other |
	mine := module instantiate.
	other := module instantiate at: 'same'.
	self should: [ (mine at: 'same') value: other ] raise: WasmWrongStoreError.
	self should: [ (mine at: 'table') at: 0 put: other ] raise: WasmWrongStoreError.
	self should: [ (mine at: 'global') value: other ] raise: WasmWrongStoreError.
	self should: [ (WasmImports in: mine store) at: 'env' at: 'f' put: other ] raise: WasmWrongStoreError.
	self assert: ((mine at: 'same') value: nil) isNil
]

{ #category : 'tests' }
WasmStoreTest >> testModuleOfAnotherEngine [

	| engine |
	engine := WasmEngine configuredWith: [ :configuration | configuration isMetered: false ].
	self should: [ module instantiateIn: (WasmStore on: engine) ] raise: WasmWrongStoreError
]

{ #category : 'tests' }
WasmStoreTest >> testStoreAndItsRuntimeAreCollected [
	"The store calls Pharo while it is freed, to release the object that a global holds. The callback must still be there, although another runtime took the place of its own."

	| instance stores |
	instance := self instanceFrom: '(module (global (export "g") (mut externref) (ref.null extern)))'.
	(instance at: 'g') value: Object new.
	stores := WeakArray with: instance store.
	self assert: stores first runtime identicalTo: WasmRuntime current.
	WasmRuntime reset.
	self deny: stores first runtime identicalTo: WasmRuntime current.
	instance := nil.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	self assert: stores first isNil
]
