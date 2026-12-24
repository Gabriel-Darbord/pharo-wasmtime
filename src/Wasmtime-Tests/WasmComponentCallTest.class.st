"
I test the calls between a component and Pharo in both ways, what an instance offers, and every way to leave a call. Example:

	WasmComponentCallTest run: #testErrorInABlock
"
Class {
	#name : 'WasmComponentCallTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'component',
		'instance'
	],
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'support' }
WasmComponentCallTest >> assertBroken [
	"After an error in the middle of a call, Wasmtime does not let the components of the store run again."

	self assert: instance store currentCall isNil.
	self deny: instance isUsable.
	self
		should: [ (instance at: 'next') value: 1 ]
		raise: WasmClosedError
		whoseDescriptionIncludes: 'Make a new instance'
		description: 'It says what to do'.
	self instantiateDoing: [ :x | x ].
	self assertUsable
]

{ #category : 'support' }
WasmComponentCallTest >> assertUsable [

	self assert: instance store currentCall isNil.
	self assert: ((instance at: 'next') value: 1) equals: 2
]

{ #category : 'support' }
WasmComponentCallTest >> instantiateDoing: aBlock [

	^ instance := component instantiateWith: [ :given | given at: 'block' do: aBlock ]
]

{ #category : 'support' }
WasmComponentCallTest >> leaveFromTheBlock [

	self instantiateDoing: [ :x | ^ #left ].
	(instance at: 'ask') value: 1.
	^ #stayed
]

{ #category : 'running' }
WasmComponentCallTest >> setUp [
	"The function 'ask' calls the block, 'turn' never ends, 'grow' asks for memory, and 'try' answers a result of WIT."

	super setUp.
	self needLibrary.
	component := WasmComponent fromText: '(component
	(import "block" (func $block (param "x" u32) (result u32)))
	(core func $block (canon lower (func $block)))
	(core module $code
		(import "" "block" (func $block (param i32) (result i32)))
		(memory (export "memory") 1)
		(data (i32.const 8) "\00\05\01\07")
		(func (export "ask") (param i32) (result i32) (call $block (local.get 0)))
		(func (export "next") (param i32) (result i32) (i32.add (local.get 0) (i32.const 1)))
		(func (export "turn") (loop (br 0)))
		(func (export "grow") (param i32) (result i32) (memory.grow (local.get 0)))
		(func (export "try") (param i32) (result i32) (i32.add (i32.const 8) (i32.mul (local.get 0) (i32.const 2))))
		(func $trap (export "trap") unreachable))
	(core instance $code (instantiate $code (with "" (instance (export "block" (func $block))))))
	(func (export "ask") (param "x" u32) (result u32) (canon lift (core func $code "ask")))
	(func (export "next") (param "x" u32) (result u32) (canon lift (core func $code "next")))
	(func (export "turn") (canon lift (core func $code "turn")))
	(func (export "grow") (param "pages" u32) (result s32) (canon lift (core func $code "grow")))
	(func (export "try") (param "fails" bool) (result (result u8 (error u8)))
		(canon lift (core func $code "try") (memory (core memory $code "memory"))))
	(func (export "trap") (canon lift (core func $code "trap"))))'
]

{ #category : 'tests' }
WasmComponentCallTest >> testBlock [

	self instantiateDoing: [ :x | x * 3 ].
	self assert: ((instance at: 'ask') value: 5) equals: 15.
	self assertUsable
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testBlockBesideAnObject [
	"A block for one function goes before the object."

	| user |
	user := (WasmComponent fromText: self textOfCache) instantiateWith: [ :given |
			        given
				        at: 'my:app/cache' put: (OrderedCollection with: 'a');
				        at: 'my:app/cache' at: 'size' do: [ 42 ] ].
	self assert: (user at: 'count') value equals: 42.
	self assert: ((user at: 'put') value: 1) equals: 'Hello'
]

{ #category : 'tests - nesting' }
WasmComponentCallTest >> testBlockCallsAnotherInstance [

	| other |
	other := self instantiateDoing: [ :x | x * 3 ].
	self instantiateDoing: [ :x | (other at: 'ask') value: x + 1 ].
	self assert: ((instance at: 'ask') value: 5) equals: 18.
	instance := component instantiateIn: other store with: [ :given | given at: 'block' do: [ :x | (other at: 'ask') value: x + 2 ] ].
	self assert: ((instance at: 'ask') value: 5) equals: 21.
	self assertUsable
]

{ #category : 'tests - nesting' }
WasmComponentCallTest >> testBlockCallsTheComponent [

	self instantiateDoing: [ :x |
			x = 0
				ifTrue: [ (instance at: 'next') value: 9 ]
				ifFalse: [ (instance at: 'ask') value: x - 1 ] ].
	self assert: ((instance at: 'ask') value: 5) equals: 10.
	self assertUsable
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testBlockWithOtherArguments [

	self
		should: [ self instantiateDoing: [ :a :b | a ] ]
		raise: WasmLinkError
		whoseDescriptionIncludes: 'takes 2 arguments'
		description: 'It is known before the component runs'
]

{ #category : 'tests - leaving' }
WasmComponentCallTest >> testErrorInABlock [
	"The error is the same object, and not a copy."

	| error |
	error := ZeroDivide new.
	self instantiateDoing: [ :x | error signal ].
	[ (instance at: 'ask') value: 5 ]
		on: ZeroDivide
		do: [ :caught | self assert: caught identicalTo: error ].
	self assertBroken
]

{ #category : 'tests - leaving' }
WasmComponentCallTest >> testErrorIsResumed [
	"A handler around the call can let it go on."

	self instantiateDoing: [ :x | Warning signal: 'late' ].
	self
		assert: ([ (instance at: 'ask') value: 5 ]
				 on: Warning
				 do: [ :warning | warning resume: 8 ])
		equals: 8.
	self assertUsable
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testImportsMissing [
	"All of them are named at once."

	self
		should: [ component instantiate ]
		raise: WasmLinkError
		whoseDescriptionIncludes: 'block'
		description: 'It names the function'.
	[
		(WasmComponent fromText: '(component
		(import "wasi:cli/environment@0.2.0" (instance (export "get" (func (result u32)))))
		(import "level" (func))
		(import "code" (core module)))') instantiate.
		self fail: 'Nothing was given' ]
		on: WasmLinkError
		do: [ :error |
			#( 'wasi:cli/environment@0.2.0' 'level' 'code' ) do: [ :each | self assert: (error messageText includesSubstring: each) ] ]
]

{ #category : 'tests' }
WasmComponentCallTest >> testInterfaceOfAnInstance [

	| other |
	other := (WasmComponent fromText: '(component
		(core module $code (func (export "seven") (result i32) i32.const 7))
		(core instance $code (instantiate $code))
		(func $seven (result u32) (canon lift (core func $code "seven")))
		(instance $numbers (export "seven" (func $seven)))
		(export "my:app/numbers@1.0.0" (instance $numbers)))') instantiate.
	self assert: other names equals: #( 'my:app/numbers@1.0.0' ).
	self assert: (other at: 'my:app/numbers@1.0.0') names equals: #( 'seven' ).
	self assert: ((other at: 'my:app/numbers') at: 'seven') value equals: 7.
	self assert: (other at: 'my:app/numbers' at: 'seven') value equals: 7.
	self
		should: [ other at: 'my:app/numbers' at: 'eight' ]
		raise: WasmArgumentError
		whoseDescriptionIncludes: 'It exports: seven'
		description: 'It says what there is'
]

{ #category : 'tests - leaving' }
WasmComponentCallTest >> testInterruptedCall [

	self instantiateDoing: [ :x | x ].
	self assert: ([ (instance at: 'turn') value ] valueWithin: 50 milliSeconds onTimeout: [ #late ]) equals: #late.
	self assertBroken
]

{ #category : 'tests - limits' }
WasmComponentCallTest >> testLimitOfFuel [

	self instantiateDoing: [ :x | x ].
	instance store fuel: 100000.
	self assertUsable.
	self should: [ (instance at: 'turn') value ] raise: WasmOutOfFuelError.
	self assertBroken
]

{ #category : 'tests - limits' }
WasmComponentCallTest >> testLimitOfMemory [
	"The component sees that it gets no memory, as a module does."

	| store |
	store := WasmStore new
		         memoryLimit: 65536 * 4;
		         yourself.
	instance := component instantiateIn: store with: [ :given | given at: 'block' do: [ :x | x ] ].
	self assert: ((instance at: 'grow') value: 2) equals: 1.
	self assert: ((instance at: 'grow') value: 2) equals: -1.
	self assertUsable.
	self
		should: [
		(WasmComponent fromText: '(component (core module $code (memory 5)) (core instance (instantiate $code)))') instantiateIn: store ]
		raise: WasmLimitError
]

{ #category : 'tests - limits' }
WasmComponentCallTest >> testLimitOfTime [

	instance := component
		            instantiateIn: (WasmStore new
				             timeLimit: 50 milliSeconds;
				             yourself)
		            with: [ :given | given at: 'block' do: [ :x | x ] ].
	self assertUsable.
	self should: [ (instance at: 'turn') value ] raise: WasmTimeLimitError.
	self assertBroken
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testModuleIsGiven [
	"A component can ask for the code of a module, and make the instance itself."

	| other |
	other := (WasmComponent fromText: '(component
		(import "numbers" (core module $numbers (export "seven" (func (result i32)))))
		(core instance $code (instantiate $numbers))
		(func (export "seven") (result u32) (canon lift (core func $code "seven"))))') instantiateWith: [ :given |
		         given at: 'numbers' put: (WasmModule fromText: '(module (func (export "seven") (result i32) i32.const 7))') ].
	self assert: (other at: 'seven') value equals: 7
]

{ #category : 'tests - leaving' }
WasmComponentCallTest >> testNonLocalReturn [

	self assert: self leaveFromTheBlock equals: #left.
	self assertBroken
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testObjectAnswersForAnInterface [
	"Each function is a message. The version of the interface can be left out."

	| cache user |
	cache := OrderedCollection withAll: #( 'a' 'b' 'c' ).
	user := (WasmComponent fromText: self textOfCache) instantiateWith: [ :given | given at: 'my:app/cache' put: cache ].
	self assert: (user at: 'count') value equals: 3.
	self assert: ((user at: 'put') value: 2) equals: 'Hello'.
	self assert: cache second equals: 'Hello'.
	self should: [ (user at: 'put') value: 4 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testObjectKeepsItsReflection [
	"The component chooses the names of its imports. It must not reach what every object understands."

	#( '"perform" (func (param "selector" string))' '"inst-var-at" (func (param "index" u32) (result u32))'
	   '"halt" (func)' ) do: [ :each |
			self
				should: [
						(WasmComponent fromText: ('(component (import "my:app/bad" (instance (export {1}))))' format: { each })) instantiateWith: [
							:given | given at: 'my:app/bad' put: OrderedCollection new ] ]
				raise: WasmLinkError ]
]

{ #category : 'tests - linking' }
WasmComponentCallTest >> testObjectWithoutTheMessages [

	self
		should: [ (WasmComponent fromText: self textOfCache) instantiateWith: [ :given | given at: 'my:app/cache' put: 5 -> 6 ] ]
		raise: WasmLinkError
		whoseDescriptionIncludes: 'my:app/cache@1.2.0.at'
		description: 'It names the function'
]

{ #category : 'tests' }
WasmComponentCallTest >> testResult [
	"A function that answers a result answers its value, or signals an error with the value of the error."

	self instantiateDoing: [ :x | x ].
	self assert: ((instance at: 'try') value: false) equals: 5.
	[
		(instance at: 'try') value: true.
		self fail: 'The function says that it failed' ]
		on: WasmResultError
		do: [ :error | self assert: error value equals: 7 ].
	self assertUsable
]

{ #category : 'tests - leaving' }
WasmComponentCallTest >> testTerminatedInABlock [

	| arrived process |
	arrived := Semaphore new.
	self instantiateDoing: [ :x |
			arrived signal.
			Semaphore new wait ].
	process := [ (instance at: 'ask') value: 1 ] fork.
	arrived wait.
	process terminate.
	self assertBroken
]

{ #category : 'tests - leaving' }
WasmComponentCallTest >> testTrap [

	self instantiateDoing: [ :x | x ].
	[
		(instance at: 'trap') value.
		self fail: 'The function traps' ]
		on: WasmTrap
		do: [ :trap |
				self assert: trap code equals: #unreachable.
				self assert: trap frames first functionName equals: 'trap' ].
	self assertBroken
]

{ #category : 'tests' }
WasmComponentCallTest >> testValueLikeABlock [

	self instantiateDoing: [ :x | x ].
	self assert: (#( 1 2 ) collect: (instance at: 'next')) equals: #( 2 3 ).
	self assert: (instance at: 'next') numArgs equals: 1.
	self should: [ (instance at: 'next') value ] raise: WasmArgumentError.
	self assertUsable
]

{ #category : 'tests' }
WasmComponentCallTest >> testWrongAnswerOfABlock [

	self instantiateDoing: [ :x | 'five' ].
	self
		should: [ (instance at: 'ask') value: 1 ]
		raise: WasmValueError
		whoseDescriptionIncludes: 'the answer for block: ''five'' is not a value of type u32'
		description: 'It names the function'.
	self assertBroken
]

{ #category : 'tests' }
WasmComponentCallTest >> testWrongArgument [
	"The component did not run, so it can still be used."

	self instantiateDoing: [ :x | x ].
	self
		should: [ (instance at: 'next') value: -1 ]
		raise: WasmValueError
		whoseDescriptionIncludes: 'argument 1 (x): -1 is not a value of type u32'
		description: 'It names the argument'.
	self assertUsable
]

{ #category : 'support' }
WasmComponentCallTest >> textOfCache [
	"What it needs is a list of texts of Pharo."

	^ '(component
	(import "my:app/cache@1.2.0" (instance $cache
		(export "at" (func (param "index" u32) (param "put" string) (result string)))
		(export "size" (func (result u32)))))
	(core module $memory
		(memory (export "memory") 1)
		(func (export "realloc") (param i32 i32 i32 i32) (result i32) (i32.const 1024))
		(data (i32.const 16) "Hello"))
	(core instance $memory (instantiate $memory))
	(core func $at (canon lower (func $cache "at")
		(memory (core memory $memory "memory")) (realloc (core func $memory "realloc"))))
	(core func $size (canon lower (func $cache "size")))
	(core module $code
		(import "cache" "at" (func $at (param i32 i32 i32 i32)))
		(import "cache" "size" (func $size (result i32)))
		(func (export "put") (param i32) (result i32)
			(call $at (local.get 0) (i32.const 16) (i32.const 5) (i32.const 32)) (i32.const 32))
		(func (export "count") (result i32) (call $size)))
	(core instance $code (instantiate $code (with "cache" (instance (export "at" (func $at)) (export "size" (func $size))))))
	(func (export "put") (param "index" u32) (result string)
		(canon lift (core func $code "put") (memory (core memory $memory "memory"))))
	(func (export "count") (result u32) (canon lift (core func $code "count"))))'
]
