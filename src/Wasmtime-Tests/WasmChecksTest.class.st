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
WasmChecksTest >> testBenchmarkGivesTheSameValuesBack [

	| benchmark component code |
	self needLibrary.
	benchmark := WasmBenchmark new.
	component := (WasmComponent fromText: benchmark valueComponentText) instantiate.
	code := (WasmModule fromText: ('(module{1})' format: { benchmark valueCodeText })) instantiate.
	self assert: ((component at: 'echo-text') value: benchmark shortText) equals: benchmark shortText.
	self assert: (benchmark echoText: benchmark shortText in: code) equals: benchmark shortText.
	self assert: ((component at: 'echo-numbers') value: #( 1 4294967295 )) equals: #( 1 4294967295 ).
	self assert: (benchmark echoNumbers: #( 1 4294967295 ) in: code) equals: #( 1 4294967295 )
]

{ #category : 'tests' }
WasmChecksTest >> testBenchmarkOfAPublishedComponent [

	| benchmark published |
	self needLibrary.
	published := self needComponentOf: WasmMarkdown.
	benchmark := WasmBenchmark new.
	self assertCollection: (benchmark publishedModules collect: [ :each | each name ]) includesAny: { published name }.
	benchmark measurePublishedModule: published.
	self assert: benchmark results size equals: 2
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
WasmChecksTest >> testRandomValues [
	"The same seed gives the same values."

	| type texts |
	type := WasmWitTuple of: {
			        (WasmWitInteger named: 'u8').
			        (WasmWitList of: WasmWitString new).
			        (WasmWitOption of: (WasmWitOption of: WasmWitCharacter new)) }.
	texts := #( 1 1 2 ) collect: [ :seed |
			         | values |
			         values := WasmRandomValues seed: seed.
			         (1 to: 10) collect: [ :index | type waveOf: (values valueFor: type) ] ].
	self assert: texts first equals: texts second.
	self deny: texts first equals: texts last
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

{ #category : 'tests' }
WasmChecksTest >> testValueCheck [

	| check |
	self needLibrary.
	self timeLimit: 1 minute.
	check := WasmValueCheck file: (self needRepositoryFile: 'components/printer.wasm').
	check run: 1000.
	self assertEmpty: check problems.
	self assert: check count equals: 1000
]

{ #category : 'tests' }
WasmChecksTest >> testValueCheckBesideCommand [

	| check |
	self needLibrary.
	self timeLimit: 1 minute.
	check := WasmValueCheck file: (self needRepositoryFile: 'components/printer.wasm').
	check command: self needCommand.
	check run: 1000.
	self assertEmpty: check problems
]

{ #category : 'tests' }
WasmChecksTest >> testValueCheckSeesAnotherValue [

	| check |
	self needLibrary.
	check := WasmValueCheck file: (self needRepositoryFile: 'components/printer.wasm').
	check expect: '1' got: '1'.
	self assertEmpty: check problems.
	check expect: '1' got: '2'.
	self assertCollection: check problems hasSameElements: #( 'expected 1, got 2' ).
	check command: '/bin/echo'.
	check checkValues: {
			#nothing.
			(#'an-s8' -> 3) }.
	self assert: check problems size equals: 2.
	self assert: (check problems last beginsWith: 'The command printed 1 values and not 2')
]

{ #category : 'tests' }
WasmChecksTest >> testValuesAsWave [

	| type |
	type := WasmWitTuple of: {
			        (WasmWitOption of: (WasmWitOption of: WasmWitBoolean new)).
			        (WasmWitResult ok: nil error: WasmWitString new).
			        (WasmWitFlags of: #( read write run )).
			        (WasmWitVariant of: {
					         (#nothing -> nil).
					         (#many -> (WasmWitList of: WasmWitFloat all last)) }) }.
	self
		assert: (type waveOf: {
					 (WasmSome of: nil).
					 (WasmResult failedWith: 'a"b').
					 #( run read ).
					 (#many -> {
						  1.5.
						  Float nan.
						  Float infinity negated }) })
		equals: '(some(none), err("a\u{22}b"), {read, run}, many([1.5, nan, -inf]))'.
	self
		assert: (type waveOf: {
					 nil.
					 WasmResult ok.
					 #(  ).
					 #nothing })
		equals: '(none, ok, {}, nothing)'
]
