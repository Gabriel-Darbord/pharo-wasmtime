"
I test the blocks of Pharo that a module calls, and every way to leave them. Example:

	WasmHostFunctionTest run: #testNonLocalReturn
"
Class {
	#name : 'WasmHostFunctionTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'module',
		'instance'
	],
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'private' }
WasmHostFunctionTest >> assertUsable [
	"After what happened, the instance and its store still work."

	self assert: instance store currentCall isNil.
	self assert: ((instance at: 'next') value: 1) equals: 2
]

{ #category : 'private' }
WasmHostFunctionTest >> instantiateDoing: aBlock [

	^ instance := module instantiateWith: [ :given | given at: 'env' at: 'block' do: aBlock ]
]

{ #category : 'private' }
WasmHostFunctionTest >> instantiateTurningAt: aDepth [
	"The module calls itself through the block, and then never ends."

	self instantiateDoing: [ :x |
			x = 0
				ifTrue: [ (instance at: 'turn') value ]
				ifFalse: [ (instance at: 'twice') value: x - 1 ] ]
]

{ #category : 'private' }
WasmHostFunctionTest >> leaveFromTheBlock [

	self instantiateDoing: [ :x | ^ #left ].
	(instance at: 'twice') value: 1.
	^ #stayed
]

{ #category : 'private' }
WasmHostFunctionTest >> leaveFromTheNestedBlock [

	self instantiateDoing: [ :x |
			x = 0 ifTrue: [ ^ #left ].
			(instance at: 'twice') value: x - 1 ].
	(instance at: 'twice') value: 3.
	^ #stayed
]

{ #category : 'running' }
WasmHostFunctionTest >> setUp [
	"The function 'twice' calls the block, and gives it again what it answered. 'turn' never ends, and 'ask' calls the block until it answers 0."

	super setUp.
	self needLibrary.
	module := WasmModule fromText: '(module
		(import "env" "block" (func $block (param i32) (result i32)))
		(global $count (export "count") (mut i32) (i32.const 0))
		(func $twice (export "twice") (param i32) (result i32)
			(global.set $count (i32.add (global.get $count) (i32.const 1)))
			local.get 0 call $block call $block)
		(func (export "next") (param i32) (result i32) local.get 0 i32.const 1 i32.add)
		(func (export "turn") (loop (br 0)))
		(func (export "ask") (loop (br_if 0 (call $block (i32.const 0)))))
		(func $trap (export "trap") unreachable))'
]

{ #category : 'tests' }
WasmHostFunctionTest >> testBlock [

	self instantiateDoing: [ :x | x * 3 ].
	self assert: ((instance at: 'twice') value: 5) equals: 45
]

{ #category : 'tests - nesting' }
WasmHostFunctionTest >> testBlockCallsItselfThroughTheModule [

	self instantiateDoing: [ :x |
			x = 0
				ifTrue: [ 0 ]
				ifFalse: [ 1 + ((instance at: 'twice') value: x - 1) ] ].
	self assert: ((instance at: 'twice') value: 4) equals: 4.
	self assertUsable
]

{ #category : 'tests - nesting' }
WasmHostFunctionTest >> testBlockCallsTheModule [

	self instantiateDoing: [ :x | (instance at: 'next') value: x ].
	self assert: ((instance at: 'twice') value: 5) equals: 7.
	self assertUsable
]

{ #category : 'tests - nesting' }
WasmHostFunctionTest >> testBlockUsesTheStore [
	"Memory and instances are at hand while the module waits."

	self instantiateDoing: [ :x |
			| other |
			other := (WasmModule fromText: '(module (memory (export "m") 1))') instantiateIn: instance store.
			instance store collectGarbage.
			(other at: 'm') growBy: x.
			(other at: 'm') pageCount ].
	self assert: ((instance at: 'twice') value: 2) equals: 4.
	self assertUsable
]

{ #category : 'tests - linking' }
WasmHostFunctionTest >> testBlockWithAType [

	| given |
	given := WasmImports in: WasmStore new.
	given at: 'env' at: 'block' type: (WasmFunctionType from: #( i32 ) to: #( i32 )) do: [ :x | x ].
	self assert: (((given instantiate: module) at: 'twice') value: 1) equals: 1.
	given at: 'env' at: 'block' type: (WasmFunctionType from: #( i64 ) to: #( i32 )) do: [ :x | x ].
	self should: [ given instantiate: module ] raise: WasmLinkError
]

{ #category : 'tests - linking' }
WasmHostFunctionTest >> testBlockWithOtherArguments [

	self
		should: [ self instantiateDoing: [ :a :b | a ] ]
		raise: WasmLinkError
		whoseDescriptionIncludes: 'takes 2 arguments'
		description: 'It is known before the module runs'
]

{ #category : 'tests' }
WasmHostFunctionTest >> testBlockWithSeveralResults [

	| swap |
	swap := ((WasmModule fromText: '(module
		(import "env" "swap" (func $swap (param i32 externref) (result externref i32)))
		(func (export "swap") (param i32 externref) (result externref i32) local.get 0 local.get 1 call $swap))') instantiateWith: [ :given |
			         given at: 'env' at: 'swap' do: [ :a :b |
					         {
						         b.
						         a } ] ]) at: 'swap'.
	self assert: (swap value: 1 value: #two) equals: #( #two 1 )
]

{ #category : 'tests' }
WasmHostFunctionTest >> testBlockWithoutResult [

	| given |
	given := OrderedCollection new.
	((WasmModule fromText: '(module
		(import "env" "log" (func $log (param i32 f64)))
		(func (export "run") i32.const 1 f64.const 2.5 call $log))') instantiateWith: [ :imports |
			 imports at: 'env' at: 'log' do: [ :a :b | given add: a -> b ] ]) in: [ :each | (each at: 'run') value ].
	self assert: given asArray equals: { (1 -> 2.5) }
]

{ #category : 'tests - errors' }
WasmHostFunctionTest >> testErrorCanBeResumed [
	"The block runs in the process of the caller, so its handlers decide as always."

	self instantiateDoing: [ :x | (Warning signal: 'add what?') + x ].
	self
		assert: ([ (instance at: 'twice') value: 1 ] on: Warning do: [ :warning | warning resume: 10 ])
		equals: 21.
	self assertUsable
]

{ #category : 'tests - errors' }
WasmHostFunctionTest >> testErrorGoesThroughTheModule [
	"The same error comes out on the other side."

	| signalled |
	self instantiateDoing: [ :x | (signalled := ZeroDivide new) signal: 'mine' ].
	[
		(instance at: 'twice') value: 1.
		self fail: 'The error must come out' ]
		on: ZeroDivide
		do: [ :error | self assert: error identicalTo: signalled ].
	self assertUsable
]

{ #category : 'tests - linking' }
WasmHostFunctionTest >> testExportGivenAsImport [

	| store other |
	store := WasmStore new.
	other := (WasmModule fromText: '(module (func (export "block") (param i32) (result i32) (i32.mul (local.get 0) (i32.const 5))))') instantiateIn: store.
	instance := module instantiateIn: store with: [ :given | given at: 'env' putAll: other ].
	self assert: ((instance at: 'twice') value: 1) equals: 25
]

{ #category : 'tests - linking' }
WasmHostFunctionTest >> testExportOfAnotherType [

	| store other |
	store := WasmStore new.
	other := (WasmModule fromText: '(module (func (export "block")))') instantiateIn: store.
	self
		should: [ module instantiateIn: store with: [ :given | given at: 'env' putAll: other ] ]
		raise: WasmLinkError
]

{ #category : 'tests' }
WasmHostFunctionTest >> testFunctionThatGetsNoMemory [

	| printer |
	self needLibrary.
	printer := WasmModule fromText: '(module
		(import "env" "print" (func $print (param i32)))
		(func (export "run") (call $print (i32.const 8))))'.
	self
		should: [
		((printer instantiateWith: [ :given | given at: 'env' at: 'print' withMemoryDo: [ :memory :number | memory ] ]) at: 'run') value ]
		raise: WasmLinkError.
	self
		should: [ printer instantiateWith: [ :given | given at: 'env' at: 'print' withMemoryDo: [ :memory | memory ] ] ]
		raise: WasmLinkError
]

{ #category : 'tests' }
WasmHostFunctionTest >> testFunctionThatGetsTheMemory [

	| printer text |
	self needLibrary.
	printer := WasmModule fromText: '(module
		(import "env" "print" (func $print (param i32 i32)))
		(memory (export "memory") 1)
		(data (i32.const 8) "hello")
		(func (export "run") (call $print (i32.const 8) (i32.const 5))))'.
	((printer instantiateWith: [ :given |
		  given at: 'env' at: 'print' withMemoryDo: [ :memory :offset :size | text := memory stringAt: offset size: size ] ]) at: 'run')
		value.
	self assert: text equals: 'hello'
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testHandlerOfALimitUsesTheStore [
	"An error of the call itself is signalled when the call is gone."

	| answer |
	self instantiateDoing: [ :x | x ].
	instance store timeLimit: 50 milliSeconds.
	answer := [ (instance at: 'turn') value ]
		          on: WasmTimeLimitError
		          do: [ :error | (instance at: 'next') value: 1 ].
	self assert: answer equals: 2.
	self assertUsable
]

{ #category : 'tests - linking' }
WasmHostFunctionTest >> testMissingImport [

	self
		should: [ module instantiate ]
		raise: WasmLinkError
		whoseDescriptionIncludes: 'env.block'
		description: 'It names what is missing'
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testNonLocalReturn [

	self assert: self leaveFromTheBlock equals: #left.
	self assertUsable.
	self assert: (instance at: 'count') value equals: 1
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testNonLocalReturnFromANestedCall [

	self assert: self leaveFromTheNestedBlock equals: #left.
	self assertUsable.
	self assert: (instance at: 'count') value equals: 4
]

{ #category : 'tests' }
WasmHostFunctionTest >> testOtherProcessesTakeTurnsWithBlocks [
	"A module that does nothing but call a block uses little fuel. A process of the same priority goes on all the same."

	| isOver |
	isOver := false.
	self instantiateDoing: [ :x |
			isOver
				ifTrue: [ 0 ]
				ifFalse: [ 1 ] ].
	instance store timeLimit: 2 seconds.
	[ isOver := true ] fork.
	(instance at: 'ask') value.
	self assert: isOver
]

{ #category : 'tests' }
WasmHostFunctionTest >> testOtherProcessesWaitForTheStore [
	"One process at a time uses a store. Another one gets it when the call is over."

	| results process |
	results := OrderedCollection new.
	self instantiateDoing: [ :x |
			50 milliSeconds wait.
			x * 2 ].
	process := [
		          20 milliSeconds wait.
		          results add: ((instance at: 'next') value: 1) ] fork.
	results add: ((instance at: 'twice') value: 1).
	1 second wait.
	self assert: results asArray equals: #( 4 2 )
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testProcessIsTerminated [
	"The block unwinds, then the module's call is dropped."

	| reached process hasUnwound |
	reached := Semaphore new.
	hasUnwound := false.
	self instantiateDoing: [ :x |
			[
				reached signal.
				Semaphore new wait ] ensure: [ hasUnwound := true ] ].
	process := [ (instance at: 'twice') value: 1 ] fork.
	reached wait.
	process terminate.
	self assert: hasUnwound.
	self assertUsable
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testProcessIsTerminatedAnywhere [

	self instantiateDoing: [ :x |
			x = 0
				ifTrue: [ 0 ]
				ifFalse: [ (instance at: 'twice') value: x - 1 ] ].
	100 timesRepeat: [
			| process |
			process := [ [ (instance at: 'twice') value: 2 ] repeat ] forkAt: Processor activePriority - 1.
			2 milliSeconds wait.
			process terminate.
			self assertUsable ]
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testProcessIsTerminatedInANestedCall [

	| reached process |
	reached := Semaphore new.
	self instantiateDoing: [ :x |
			x = 0 ifTrue: [
					reached signal.
					Semaphore new wait ].
			(instance at: 'twice') value: x - 1 ].
	process := [ (instance at: 'twice') value: 3 ] fork.
	reached wait.
	process terminate.
	self assertUsable
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testProcessIsTerminatedWhileTheModuleRuns [

	| process |
	self instantiateTurningAt: 3.
	process := [ (instance at: 'twice') value: 3 ] fork.
	50 milliSeconds wait.
	process terminate.
	self assertUsable
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testTimeoutAnywhere [

	self instantiateDoing: [ :x |
			x = 0
				ifTrue: [ 0 ]
				ifFalse: [ (instance at: 'twice') value: x - 1 ] ].
	100 timesRepeat: [
			[ [ (instance at: 'twice') value: 2 ] repeat ] valueWithin: 2 milliSeconds onTimeout: [ ].
			self assertUsable ]
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testTimeoutBlockCannotUseTheStore [
	"It is evaluated on top of the call, which is there until the block is over."

	self instantiateTurningAt: 1.
	self
		should: [ [ (instance at: 'twice') value: 1 ] valueWithin: 50 milliSeconds onTimeout: [ (instance at: 'next') value: 1 ] ]
		raise: WasmError
		whoseDescriptionIncludes: 'in the middle of a call'
		description: 'It says what to do'.
	self assertUsable
]

{ #category : 'tests - leaving' }
WasmHostFunctionTest >> testTimeoutInANestedCall [
	"The exception comes from another process, while the inner module runs."

	self instantiateTurningAt: 3.
	self assert: ([ (instance at: 'twice') value: 3 ] valueWithin: 50 milliSeconds onTimeout: [ #timeout ]) equals: #timeout.
	self assertUsable
]

{ #category : 'tests - nesting' }
WasmHostFunctionTest >> testTrapInANestedCall [
	"The block can handle it. If not, it ends all calls."

	self instantiateDoing: [ :x |
			[ (instance at: 'trap') value ]
				on: WasmTrap
				do: [ :trap | x + 10 ] ].
	self assert: ((instance at: 'twice') value: 1) equals: 21.
	self instantiateDoing: [ :x | (instance at: 'trap') value ].
	self should: [ (instance at: 'twice') value: 1 ] raise: WasmTrap.
	self assertUsable
]

{ #category : 'tests - errors' }
WasmHostFunctionTest >> testWrongResult [

	self instantiateDoing: [ :x | 'text' ].
	self should: [ (instance at: 'twice') value: 1 ] raise: WasmArgumentError.
	self assertUsable
]
