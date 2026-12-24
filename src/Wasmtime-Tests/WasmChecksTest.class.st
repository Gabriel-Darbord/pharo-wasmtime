"
I test the checks of the package Wasmtime-Development in small: that they pass, and that they see what they look for. scripts/check_image.sh and scripts/check_restart.sh run them in full.

	WasmChecksTest suite run
"
Class {
	#name : 'WasmChecksTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Development',
	#package : 'Wasmtime-Tests',
	#tag : 'Development'
}

{ #category : 'tests' }
WasmChecksTest >> testBenchmarkComputesTheSame [

	| benchmark instance |
	self needLibrary.
	benchmark := WasmBenchmark new.
	instance := benchmark instanceOf: (WasmModule fromText: benchmark moduleText).
	self assert: ((instance at: 'fibonacci') value: 15) equals: 610.
	self assert: (benchmark fibonacci: 15) equals: 610.
	self assert: ((instance at: 'primesBelow') value: 1000) equals: 168.
	self assert: (benchmark primesBelow: 1000) equals: 168
]

{ #category : 'tests' }
WasmChecksTest >> testBenchmarkReport [

	| benchmark |
	benchmark := WasmBenchmark new.
	self assert: (benchmark textFor: 2.345) equals: '2.3 microseconds'.
	self assert: (benchmark textFor: 15400) equals: '15 milliseconds'.
	benchmark measure: 'nothing' times: 1 do: [ ].
	self assert: benchmark report lines third equals: '| nothing | 0.0 microseconds |'
]

{ #category : 'tests' }
WasmChecksTest >> testCountingLibrarySeesWhatIsLeft [

	| library engine module |
	self needLibrary.
	library := WasmCountingLibrary on: WasmLibrary find file.
	engine := WasmEngine on: (WasmRuntime on: library) configuration: WasmConfiguration new.
	module := WasmModule fromText: '(module)' engine: engine.
	self assert: (library left at: #module) equals: 1.
	self assert: (library left at: #engine) equals: 1.
	self should: [ WasmModule fromText: '(module' engine: engine ] raise: WasmModuleError.
	self deny: (library left includesKey: #error).
	module close.
	self deny: (library left includesKey: #module)
]

{ #category : 'tests' }
WasmChecksTest >> testLeakCheck [

	| check |
	self needLibrary.
	self timeLimit: 2 minutes.
	check := WasmLeakCheck new.
	check run: 24.
	self assertEmpty: check objectsLeft.
	self assert: (check report includesSubstring: 'trap 6')
]

{ #category : 'tests' }
WasmChecksTest >> testProcessMemory [

	OSPlatform current isWindows ifTrue: [ self skip: 'Windows has no command for it' ].
	self assert: (WasmProcessMemory new residentBytes between: 10 * 1024 * 1024 and: 2 ** 40)
]

{ #category : 'tests' }
WasmChecksTest >> testStressCheck [

	| check |
	self needLibrary.
	self timeLimit: 1 minute.
	check := WasmStressCheck new.
	check run: 700.
	self assertEmpty: check problems.
	self assert: check trapCount >= 700.
	self assert: check calls size > check trapCount
]

{ #category : 'tests' }
WasmChecksTest >> testStressCheckSeesAnotherTrap [

	| check instance |
	instance := self instanceFrom: '(module (func (export "unreachable") unreachable))'.
	check := WasmStressCheck new.
	check call: (instance at: 'unreachable') expecting: #unreachable.
	self assertEmpty: check problems.
	check call: (instance at: 'unreachable') expecting: #stackOverflow.
	self assertCollection: check problems hasSameElements: #( 'expected stackOverflow, got unreachable' )
]

{ #category : 'tests' }
WasmChecksTest >> testTrapsOfTheSuite [
	"The checks trap in every way that the WebAssembly test suite has."

	self
		assertCollection: WasmSurvivalCheck new expectedCodes
		includesAll: (WasmScript trapCodes values flatCollect: [ :each | each ])
]
