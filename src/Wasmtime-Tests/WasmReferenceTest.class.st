"
I test the objects of Pharo that a module holds, and the objects of a module that Pharo holds. Example:

	WasmReferenceTest run: #testObjectIsForgotten
"
Class {
	#name : 'WasmReferenceTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'tests' }
WasmReferenceTest >> testManyObjects [
	"More than the store has room for at once."

	| function |
	function := (self instanceFrom: '(module (func (export "same") (param externref) (result externref) local.get 0))') at: 'same'.
	1 to: 20000 do: [ :each | self assert: (function value: each) equals: each ].
	function store collectGarbage.
	self assertEmpty: function store heldObjects
]

{ #category : 'tests' }
WasmReferenceTest >> testObjectIsForgotten [
	"The store holds an object of Pharo as long as a module can reach it."

	| instance table |
	instance := self instanceFrom: '(module (table (export "table") 1 externref))'.
	table := instance at: 'table'.
	table at: 0 put: 'mine'.
	instance store collectGarbage.
	self assert: instance store heldObjects asArray equals: #( 'mine' ).
	table at: 0 put: nil.
	instance store collectGarbage.
	self assertEmpty: instance store heldObjects
]

{ #category : 'tests' }
WasmReferenceTest >> testReferenceInABlock [
	"What a block gets from a module can be kept after the call."

	| kept instance |
	self needLibrary.
	instance := (WasmModule fromText: '(module
		(type $box (struct (field i32)))
		(import "env" "keep" (func $keep (param anyref) (result anyref)))
		(func (export "run") (param i32) (result i32)
			(struct.get $box 0 (ref.cast (ref $box) (call $keep (struct.new $box (local.get 0))))))
		(func (export "value") (param anyref) (result i32) (struct.get $box 0 (ref.cast (ref $box) (local.get 0)))))') instantiateWith: [
			            :given |
			            given at: 'env' at: 'keep' do: [ :box |
					            instance store collectGarbage.
					            kept := box ] ].
	self assert: ((instance at: 'run') value: 12) equals: 12.
	instance store collectGarbage.
	self assert: ((instance at: 'value') value: kept) equals: 12
]

{ #category : 'tests' }
WasmReferenceTest >> testReferenceOfAnotherStore [

	| module point |
	self needLibrary.
	module := WasmModule fromText: '(module
		(type $array (array i32))
		(func (export "make") (result anyref) (array.new $array (i32.const 1) (i32.const 2)))
		(func (export "take") (param anyref)))'.
	point := (module instantiate at: 'make') value.
	self assert: point isArray.
	self should: [ (module instantiate at: 'take') value: point ] raise: WasmWrongStoreError
]

{ #category : 'tests' }
WasmReferenceTest >> testSmallInteger [
	"An integer of 31 bits in a reference is an Integer in Pharo."

	| instance |
	instance := self instanceFrom: '(module
		(func (export "box") (param i32) (result anyref) (ref.i31 (local.get 0)))
		(func (export "unbox") (param anyref) (result i32) (i31.get_s (ref.cast (ref i31) (local.get 0)))))'.
	self assert: ((instance at: 'box') value: -7) equals: -7.
	self assert: ((instance at: 'unbox') value: -7) equals: -7
]

{ #category : 'tests' }
WasmReferenceTest >> testStructure [
	"An object that a module made stays while Pharo holds it."

	| instance point |
	instance := self instanceFrom: '(module
		(type $point (struct (field i32) (field i32)))
		(func (export "make") (param i32 i32) (result anyref) (struct.new $point (local.get 0) (local.get 1)))
		(func (export "x") (param anyref) (result i32) (struct.get $point 0 (ref.cast (ref $point) (local.get 0)))))'.
	point := (instance at: 'make') value: 3 value: 4.
	self assert: point isStruct.
	self deny: point isArray.
	instance store collectGarbage.
	self assert: ((instance at: 'x') value: point) equals: 3.
	self should: [ (instance at: 'x') value: nil ] raise: WasmTrap
]
