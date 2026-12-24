"
I compile modules, with one configuration. Most programs need only the default engine, which they never name.

Example:

	WasmEngine default.
	WasmEngine configuredWith: [ :configuration | configuration stackSize: 256 * 1024 ]

A module and the store it runs in must have the same engine.

Instance variables:
- runtime: the library in use
- handle: owns the wasm_engine_t
- configuration: the WasmConfiguration that I was made with
- systemModule: the WasmModule that WasmProgramRun needs, once compiled
"
Class {
	#name : 'WasmEngine',
	#superclass : 'Object',
	#instVars : [
		'runtime',
		'handle',
		'configuration',
		'systemModule'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'instance creation' }
WasmEngine class >> configuredWith: aBlock [
	"A new engine. The block gets the WasmConfiguration to change."

	| configuration |
	configuration := WasmConfiguration new.
	aBlock value: configuration.
	^ self on: WasmRuntime current configuration: configuration
]

{ #category : 'accessing' }
WasmEngine class >> default [
	"The engine of the modules and the stores that name none. The image has one, from its start to its end."

	^ WasmRuntime current defaultEngine
]

{ #category : 'instance creation' }
WasmEngine class >> on: aRuntime configuration: aConfiguration [

	^ self new
		  runtime: aRuntime configuration: aConfiguration;
		  yourself
]

{ #category : 'accessing' }
WasmEngine >> address [

	^ handle address
]

{ #category : 'accessing' }
WasmEngine >> configuration [
	"What I was made with. To change it has no effect."

	^ configuration
]

{ #category : 'accessing' }
WasmEngine >> library [

	^ runtime library
]

{ #category : 'private' }
WasmEngine >> refuseConfiguration [
	"The function of C answers no reason."

	WasmError signal:
		('Wasmtime refuses this configuration, and does not say why. A feature may need another one that is disabled, such as #relaxedSimd, which needs #simd. Chosen here: {1}.'
			 format: { configuration features })
]

{ #category : 'accessing' }
WasmEngine >> runtime [

	^ runtime
]

{ #category : 'initialization' }
WasmEngine >> runtime: aRuntime configuration: aConfiguration [

	| address |
	runtime := aRuntime.
	configuration := aConfiguration.
	address := runtime library call: #wasm_engine_new_with_config with: { (aConfiguration newNativeFrom: runtime library) }.
	address isNull ifTrue: [ self refuseConfiguration ].
	handle := runtime
		          own: address
		          releasedBy: #wasm_engine_delete
		          named: 'engine'
		          for: self
]

{ #category : 'private' }
WasmEngine >> systemModule [
	"See WasmSystemFunction class>>#moduleText."

	^ systemModule ifNil: [ systemModule := WasmModule fromText: WasmSystemFunction moduleText engine: self ]
]
