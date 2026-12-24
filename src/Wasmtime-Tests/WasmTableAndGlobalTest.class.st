"
I test the tables and the global variables of a module. Example:

	WasmTableAndGlobalTest run: #testTableOfFunctions
"
Class {
	#name : 'WasmTableAndGlobalTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'tests - globals' }
WasmTableAndGlobalTest >> testGlobal [

	| instance count |
	instance := self instanceFrom: '(module
		(global $count (export "count") (mut i32) (i32.const 3))
		(global (export "fixed") f64 (f64.const 1.5))
		(func (export "add") (global.set $count (i32.add (global.get $count) (i32.const 1)))))'.
	count := instance at: 'count'.
	self assert: count value equals: 3.
	(instance at: 'add') value.
	self assert: count value equals: 4.
	count value: 10.
	(instance at: 'add') value.
	self assert: count value equals: 11.
	self should: [ count value: 'x' ] raise: WasmArgumentError.
	self assert: (instance at: 'fixed') value equals: 1.5.
	self should: [ (instance at: 'fixed') value: 2 ] raise: WasmError
]

{ #category : 'tests - globals' }
WasmTableAndGlobalTest >> testGlobalMadeInPharo [
	"Two modules can share it."

	| store global module first second |
	self needLibrary.
	store := WasmStore new.
	global := WasmGlobal in: store type: (WasmGlobalType of: #i32 isMutable: true) value: 5.
	module := WasmModule fromText: '(module
		(import "env" "count" (global $count (mut i32)))
		(func (export "add") (global.set $count (i32.add (global.get $count) (i32.const 1)))))'.
	first := module instantiateIn: store with: [ :given | given at: 'env' at: 'count' put: global ].
	second := module instantiateIn: store with: [ :given | given at: 'env' at: 'count' put: global ].
	(first at: 'add') value.
	(second at: 'add') value.
	self assert: global value equals: 7
]

{ #category : 'tests - tables' }
WasmTableAndGlobalTest >> testImpossibleTable [
	"C answers null for these types."

	| store |
	self needLibrary.
	store := WasmStore new.
	#( #( externref 5 1 nil ) #( externref -1 nil nil ) #( externref 0 4294967296 nil ) #( externref 4294967296 nil nil )
	   #( i32 1 3 5 ) ) do: [ :each |
			self
				should: [ WasmTable in: store type: (WasmTableType of: each first from: each second to: each third) value: each fourth ]
				raise: WasmArgumentError
				whoseDescriptionIncludes: 'There can be no table'
				description: 'It names the type' ]
]

{ #category : 'tests - tables' }
WasmTableAndGlobalTest >> testTableMadeInPharo [

	| store table |
	self needLibrary.
	store := WasmStore new.
	table := WasmTable in: store type: (WasmTableType of: #externref from: 2 to: nil) value: 'a'.
	self assert: table asArray equals: #( 'a' 'a' ).
	self should: [ WasmTable in: store type: (WasmTableType of: #funcref from: 1 to: nil) value: 'a' ] raise: WasmArgumentError
]

{ #category : 'tests - tables' }
WasmTableAndGlobalTest >> testTableOfFunctions [

	| instance table |
	instance := self instanceFrom: '(module
		(table (export "table") 3 5 funcref)
		(elem (i32.const 0) $double)
		(type $unary (func (param i32) (result i32)))
		(func $double (export "double") (param i32) (result i32) (i32.mul (local.get 0) (i32.const 2)))
		(func (export "call") (param i32 i32) (result i32) local.get 1 local.get 0 call_indirect (type $unary)))'.
	table := instance at: 'table'.
	self assert: table size equals: 3.
	self assert: ((table at: 0) value: 21) equals: 42.
	self assert: (table at: 1) isNil.
	self should: [ (instance at: 'call') value: 1 value: 5 ] raise: WasmTrap.
	table at: 1 put: (instance at: 'double').
	self assert: ((instance at: 'call') value: 1 value: 5) equals: 10.
	self should: [ table at: 3 ] raise: SubscriptOutOfBounds.
	self should: [ table at: 0 put: 'x' ] raise: WasmArgumentError
]

{ #category : 'tests - tables' }
WasmTableAndGlobalTest >> testTableOfFunctionsTakesABlock [
	"A block becomes a function with a type first."

	| instance triple |
	instance := self instanceFrom: '(module
		(table (export "table") 1 funcref)
		(func (export "call") (param i32) (result i32) local.get 0 i32.const 0 call_indirect (param i32) (result i32)))'.
	triple := WasmFunction in: instance store type: (WasmFunctionType from: #( i32 ) to: #( i32 )) do: [ :x | x * 3 ].
	self assert: (triple value: 5) equals: 15.
	(instance at: 'table') at: 0 put: triple.
	self assert: ((instance at: 'call') value: 7) equals: 21
]

{ #category : 'tests - tables' }
WasmTableAndGlobalTest >> testTableOfObjects [

	| table |
	table := (self instanceFrom: '(module (table (export "table") 1 3 externref))') at: 'table'.
	table at: 0 put: 3 @ 4.
	self assert: (table at: 0) equals: 3 @ 4.
	self assert: (table growBy: 2 with: #new) equals: 1.
	self assert: table asArray equals: {
			(3 @ 4).
			#new.
			#new }.
	self should: [ table growBy: 1 with: nil ] raise: WasmLimitError.
	self assert: table size equals: 3
]

{ #category : 'tests' }
WasmTableAndGlobalTest >> testTag [
	"A tag has no value. It is given to another module, which can then catch what the first one throws."

	| store thrower catcher tag |
	self needLibrary.
	store := WasmStore new.
	thrower := (WasmModule fromText: '(module
	(tag $failure (export "failure") (param i32))
	(func (export "fail") (throw $failure (i32.const 7))))') instantiateIn: store.
	tag := thrower at: 'failure'.
	self assert: tag class equals: WasmTag.
	catcher := (WasmModule fromText: '(module
	(import "thrower" "failure" (tag $failure (param i32)))
	(import "thrower" "fail" (func $fail))
	(func (export "run") (result i32)
		(block $caught (result i32)
			(try_table (catch $failure $caught) (call $fail))
			(i32.const 0))))') instantiateIn: store with: [ :imports |
			           imports
				           at: 'thrower' at: 'failure' put: tag;
				           at: 'thrower' at: 'fail' put: (thrower at: 'fail') ].
	self assert: (catcher at: 'run') value equals: 7
]
