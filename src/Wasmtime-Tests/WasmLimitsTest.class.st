"
I test the limits of time, fuel, memory, tables and stack. Example:

	WasmLimitsTest run: #testImageAnswersDuringAnEndlessLoop
"
Class {
	#name : 'WasmLimitsTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'private' }
WasmLimitsTest >> endless [

	^ self instanceFrom: '(module
		(func (export "loop") (loop br 0))
		(func (export "one") (result i32) i32.const 1))'
]

{ #category : 'tests - memory' }
WasmLimitsTest >> testCountLimits [

	| store module |
	self needLibrary.
	store := WasmStore new.
	store
		memoryCountLimit: 2;
		tableCountLimit: 1.
	module := WasmModule fromText: '(module (memory 1))'.
	2 timesRepeat: [ module instantiateIn: store ].
	self should: [ module instantiateIn: store ] raise: WasmLimitError.
	module := WasmModule fromText: '(module (table 1 funcref))'.
	module instantiateIn: store.
	self should: [ module instantiateIn: store ] raise: WasmLimitError.
	store := WasmStore new
		         instanceCountLimit: 2;
		         yourself.
	module := WasmModule fromText: '(module)'.
	2 timesRepeat: [ module instantiateIn: store ].
	self should: [ module instantiateIn: store ] raise: WasmLimitError
]

{ #category : 'tests - time' }
WasmLimitsTest >> testEndlessLoopIsTerminated [
	"Without a limit, the end of the process ends the module."

	| instance process |
	instance := self endless.
	process := [ (instance at: 'loop') value ] forkAt: Processor userBackgroundPriority.
	50 milliSeconds wait.
	process terminate.
	self assert: (instance at: 'one') value equals: 1
]

{ #category : 'tests - fuel' }
WasmLimitsTest >> testEngineThatDoesNotCount [

	| engine store |
	self needLibrary.
	engine := WasmEngine configuredWith: [ :configuration | configuration isMetered: false ].
	store := WasmStore on: engine.
	self should: [ store fuel: 10 ] raise: WasmError.
	self should: [ store timeLimit: 1 second ] raise: WasmError.
	self
		assert:
			(((WasmModule fromBytes: (WasmModule bytesFromText: '(module (func (export "one") (result i32) i32.const 1))') engine: engine)
				  instantiateIn: store) at: 'one') value
		equals: 1
]

{ #category : 'tests - fuel' }
WasmLimitsTest >> testFuel [

	| instance |
	instance := self endless.
	instance store fuel: 10000.
	self should: [ (instance at: 'loop') value ] raise: WasmOutOfFuelError.
	self assert: instance store fuel equals: 0.
	self should: [ (instance at: 'one') value ] raise: WasmOutOfFuelError.
	instance store fuel: 100.
	self assert: (instance at: 'one') value equals: 1.
	self assert: (instance store fuel between: 90 and: 99)
]

{ #category : 'tests - time' }
WasmLimitsTest >> testImageAnswersDuringAnEndlessLoop [
	"A process of the same priority gets its turn, again and again."

	| instance count process |
	instance := self endless.
	instance store timeLimit: 300 milliSeconds.
	count := 0.
	process := [
		           [
			           count := count + 1.
			           Processor yield ] repeat ] fork.
	[ self should: [ (instance at: 'loop') value ] raise: WasmTimeLimitError ] ensure: [ process terminate ].
	self assert: count > 5
]

{ #category : 'tests - memory' }
WasmLimitsTest >> testMemoryLimit [

	| store memory |
	self needLibrary.
	store := WasmStore new
		         memoryLimit: 65536 * 2;
		         yourself.
	memory := ((WasmModule fromText: '(module (memory (export "m") 1))') instantiateIn: store) at: 'm'.
	memory growBy: 1.
	self should: [ memory growBy: 1 ] raise: WasmLimitError.
	self should: [ (WasmModule fromText: '(module (memory 3))') instantiateIn: store ] raise: WasmLimitError
]

{ #category : 'tests - stack' }
WasmLimitsTest >> testStack [

	| engine depth |
	self needLibrary.
	depth := [ :anEngine |
		         | instance |
		         instance := (WasmModule
			                      fromBytes: (WasmModule bytesFromText: '(module
			(global $depth (export "depth") (mut i32) (i32.const 0))
			(func $down (export "down") (global.set $depth (i32.add (global.get $depth) (i32.const 1))) call $down))')
			                      engine: anEngine) instantiate.
		         [
			         (instance at: 'down') value.
			         self fail: 'The recursion must end' ]
			         on: WasmTrap
			         do: [ :trap | self assert: trap code equals: #stackOverflow ].
		         (instance at: 'depth') value ].
	engine := WasmEngine configuredWith: [ :configuration | configuration stackSize: 100000 ].
	self assert: (depth value: engine) * 2 < (depth value: WasmEngine default)
]

{ #category : 'tests - memory' }
WasmLimitsTest >> testTableLimit [

	| store |
	self needLibrary.
	store := WasmStore new
		         tableLimit: 10;
		         yourself.
	self should: [ (WasmModule fromText: '(module (table 11 funcref))') instantiateIn: store ] raise: WasmLimitError
]

{ #category : 'tests - memory' }
WasmLimitsTest >> testTenGigabytes [
	"A module that wants them at once is refused. One that asks later gets the answer -1."

	| instance |
	self needLibrary.
	self should: [ (WasmModule fromText: '(module (memory i64 163840))') instantiate ] raise: WasmLimitError.
	instance := self instanceFrom: '(module
		(memory i64 1)
		(func (export "grow") (param i64) (result i64) local.get 0 memory.grow))'.
	self assert: ((instance at: 'grow') value: 163840) equals: -1.
	self assert: ((instance at: 'grow') value: 1) equals: 1
]

{ #category : 'tests - time' }
WasmLimitsTest >> testTimeLimit [

	| instance duration |
	instance := self endless.
	instance store timeLimit: 100 milliSeconds.
	duration := [ self should: [ (instance at: 'loop') value ] raise: WasmTimeLimitError ] timeToRun.
	"The two clocks differ by some milliseconds."
	self assert: duration >= 90 milliSeconds.
	self assert: duration < 5 seconds.
	self assert: (instance at: 'one') value equals: 1
]

{ #category : 'tests - time' }
WasmLimitsTest >> testTimeLimitHoldsForNestedCalls [
	"The block cannot give the module more time."

	| instance store |
	self needLibrary.
	store := WasmStore new
		         timeLimit: 100 milliSeconds;
		         yourself.
	instance := (WasmModule fromText: '(module
		(import "env" "again" (func $again))
		(func (export "loop") (loop br 0))
		(func (export "run") call $again))')
		            instantiateIn: store
		            with: [ :given | given at: 'env' at: 'again' do: [ (instance at: 'loop') value ] ].
	self should: [ (instance at: 'run') value ] raise: WasmTimeLimitError
]
