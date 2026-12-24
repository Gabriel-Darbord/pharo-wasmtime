"
I check the engines and their configurations.

	WasmEngineTest suite run
"
Class {
	#name : 'WasmEngineTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Library',
	#package : 'Wasmtime-Tests',
	#tag : 'Library'
}

{ #category : 'running' }
WasmEngineTest >> setUp [

	super setUp.
	self needLibrary
]

{ #category : 'tests' }
WasmEngineTest >> testDefaultEngineIsShared [

	self assert: WasmEngine default identicalTo: WasmEngine default.
	self deny: WasmEngine default address isNull
]

{ #category : 'tests' }
WasmEngineTest >> testRefusedConfiguration [

	self
		should: [ WasmEngine configuredWith: [ :configuration | configuration disable: #simd ] ]
		raise: WasmError
		whoseDescriptionIncludes: 'refuses this configuration'
		description: 'Relaxed SIMD needs SIMD'.
	self deny: (WasmEngine configuredWith: [ :configuration |
				 configuration
					 disable: #relaxedSimd;
					 disable: #simd ]) address isNull
]

{ #category : 'tests' }
WasmEngineTest >> testUnknownFeature [

	self
		should: [ WasmEngine configuredWith: [ :configuration | configuration enable: #magic ] ]
		raise: WasmError
		whoseDescriptionIncludes: 'tailCalls'
		description: 'It names those that exist'
]
