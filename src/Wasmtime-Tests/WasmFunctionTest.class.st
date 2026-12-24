"
I test calls of a module's functions, with each type of value, and their traps. Example:

	WasmFunctionTest run: #testTrapHasCodeAndFrames
"
Class {
	#name : 'WasmFunctionTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'private' }
WasmFunctionTest >> identityOf: aTypeName [
	"A function that answers its argument."

	^ (self instanceFrom: ('(module (func (export "same") (param {1}) (result {1}) local.get 0))' format: { aTypeName })) at: 'same'
]

{ #category : 'tests - values' }
WasmFunctionTest >> testFloats [

	| function |
	function := self identityOf: #f64.
	self assert: (function value: 0.1) equals: 0.1.
	self assert: (function value: 3) equals: 3.0.
	self assert: (function value: 1 / 4) equals: 0.25.
	self assert: (function value: Float nan) isNaN.
	self assert: (function value: Float infinity) equals: Float infinity.
	self should: [ function value: 'x' ] raise: WasmArgumentError.
	function := self identityOf: #f32.
	self assert: (function value: 0.5) equals: 0.5.
	self assert: (function value: 0.1) equals: (Float fromIEEE32Bit: 0.1 asIEEE32BitWord)
]

{ #category : 'tests - values' }
WasmFunctionTest >> testFunctions [

	| function |
	function := self identityOf: #funcref.
	self assert: (function value: function) equals: function.
	self assert: (function value: nil) isNil.
	self should: [ function value: [ 3 ] ] raise: WasmArgumentError
]

{ #category : 'tests - traps' }
WasmFunctionTest >> testInstanceGoesOnAfterATrap [

	| instance |
	instance := self instanceFrom: '(module
		(global $count (mut i32) (i32.const 0))
		(func (export "count") (result i32)
			(global.set $count (i32.add (global.get $count) (i32.const 1)))
			(if (i32.eq (global.get $count) (i32.const 2)) (then unreachable))
			global.get $count))'.
	self assert: (instance at: 'count') value equals: 1.
	self should: [ (instance at: 'count') value ] raise: WasmTrap.
	self assert: (instance at: 'count') value equals: 3
]

{ #category : 'tests - values' }
WasmFunctionTest >> testIntegers [
	"An integer of WebAssembly has no sign. It can be given with a sign or without, and comes back with one."

	| function |
	function := self identityOf: #i32.
	self assert: (function value: 7) equals: 7.
	self assert: (function value: -1) equals: -1.
	self assert: (function value: 16rFFFFFFFF) equals: -1.
	self should: [ function value: 2 ** 32 ] raise: WasmArgumentError.
	self should: [ function value: (2 ** 31) negated - 1 ] raise: WasmArgumentError.
	self should: [ function value: 1.5 ] raise: WasmArgumentError.
	self should: [ function value: nil ] raise: WasmArgumentError.
	function := self identityOf: #i64.
	self assert: (function value: (2 ** 63) negated) equals: (2 ** 63) negated.
	self assert: (function value: 2 ** 63 - 1) equals: 2 ** 63 - 1.
	self should: [ function value: 2 ** 64 ] raise: WasmArgumentError
]

{ #category : 'tests' }
WasmFunctionTest >> testLikeABlock [

	| add |
	add := (self instanceFrom: '(module (func (export "add") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add))') at:
		       'add'.
	self assert: add numArgs equals: 2.
	self assert: (#( 1 2 3 ) inject: 0 into: add) equals: 6.
	self assert: (#( 1 2 ) with: #( 10 20 ) collect: add) equals: #( 11 22 ).
	self assert: (add valueWithArguments: #( 40 2 )) equals: 42
]

{ #category : 'tests - values' }
WasmFunctionTest >> testObjects [
	"A module can pass an object of Pharo on, but never look into it."

	| function object |
	function := self identityOf: #externref.
	object := Object new.
	self assert: (function value: object) identicalTo: object.
	self assert: (function value: nil) isNil
]

{ #category : 'tests - results' }
WasmFunctionTest >> testResults [

	| instance |
	instance := self instanceFrom: '(module
		(func (export "none"))
		(func (export "one") (result i32) i32.const 1)
		(func (export "three") (result i32 f64 i64) i32.const 1 f64.const 2.5 i64.const 3))'.
	self assert: (instance at: 'none') value isNil.
	self assert: (instance at: 'one') value equals: 1.
	self assert: (instance at: 'three') value equals: #( 1 2.5 3 )
]

{ #category : 'tests - traps' }
WasmFunctionTest >> testTrapHasCodeAndFrames [

	| instance |
	instance := self instanceFrom: '(module $calculator
		(func $divide (param i32 i32) (result i32) local.get 0 local.get 1 i32.div_s)
		(func $half (export "half") (result i32) i32.const 1 i32.const 0 call $divide))'.
	[
		(instance at: 'half') value.
		self fail: 'The division must trap' ]
		on: WasmTrap
		do: [ :trap |
				self assert: trap code equals: #integerDivisionByZero.
				self assert: (trap frames collect: [ :each | each functionName ] as: Array) equals: #( 'divide' 'half' ).
				self assert: trap frames first moduleName equals: 'calculator' ]
]

{ #category : 'tests - traps' }
WasmFunctionTest >> testTrapWhileStarting [
	"The start function of a module runs when the instance is made."

	self needLibrary.
	self should: [ (WasmModule fromText: '(module (func $start unreachable) (start $start))') instantiate ] raise: WasmTrap
]

{ #category : 'tests - traps' }
WasmFunctionTest >> testUncaughtException [

	| instance |
	instance := self instanceFrom: '(module
		(tag $problem (param i32 f64))
		(func (export "fail") i32.const 7 f64.const 1.5 throw $problem)
		(func (export "one") (result i32) i32.const 1))'.
	[
		(instance at: 'fail') value.
		self fail: 'The exception must come out' ]
		on: WasmUncaughtException
		do: [ :exception | self assert: exception values asArray equals: #( 7 1.5 ) ].
	self assert: (instance at: 'one') value equals: 1
]

{ #category : 'tests - values' }
WasmFunctionTest >> testVector [

	| function bytes |
	function := self identityOf: #v128.
	bytes := (1 to: 16) asByteArray.
	self assert: (function value: bytes) equals: bytes.
	self should: [ function value: #[ 1 2 ] ] raise: WasmArgumentError
]

{ #category : 'tests' }
WasmFunctionTest >> testWrongNumberOfArguments [

	self
		should: [ (self identityOf: #i32) value ]
		raise: WasmArgumentError
		whoseDescriptionIncludes: '(i32) -> (i32)'
		description: 'It shows the type'
]
