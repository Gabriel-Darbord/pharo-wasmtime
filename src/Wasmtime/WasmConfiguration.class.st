"
I say how an engine compiles modules and which parts of WebAssembly they may use.

Example:

	| engine |
	engine := WasmEngine configuredWith: [ :configuration |
		configuration
			stackSize: 256 * 1024;
			disable: #threads ].
	WasmModule fromText: '(module)' engine: engine

One thing cannot be chosen. Wasmtime can find some traps, such as a read outside the memory, with the signals of the processor. This is always off here, because the VM of Pharo catches the same signals: see the page docs/safety.md. The compiled code checks its limits itself.

Instance variables:
- stackSize: how many bytes of stack the code of a module may use
- isMetered: whether the code counts what it executes. Without it, a module cannot be stopped, and the image waits until it is done
- isOptimized: whether the compiler works longer to make faster code
- features: true or false for each proposal of WebAssembly that was chosen here. The others stay as Wasmtime has them
"
Class {
	#name : 'WasmConfiguration',
	#superclass : 'Object',
	#instVars : [
		'stackSize',
		'isMetered',
		'isOptimized',
		'features'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'accessing' }
WasmConfiguration class >> features [
	"The proposals of WebAssembly that can be chosen, and the function of C for each. Those whose name begins with component are for components only."

	^ {
		  (#bulkMemory -> #wasmtime_config_wasm_bulk_memory_set).
		  (#componentAccessors -> #wasmtime_config_wasm_component_model_accessors_set).
		  (#componentCanonicalNames -> #wasmtime_config_wasm_component_model_canonical_names_set).
		  (#componentImplements -> #wasmtime_config_wasm_component_model_implements_set).
		  (#componentMaps -> #wasmtime_config_wasm_component_model_map_set).
		  (#customPageSizes -> #wasmtime_config_wasm_custom_page_sizes_set).
		  (#exceptions -> #wasmtime_config_wasm_exceptions_set).
		  (#functionReferences -> #wasmtime_config_wasm_function_references_set).
		  (#garbageCollection -> #wasmtime_config_wasm_gc_set).
		  (#memory64 -> #wasmtime_config_wasm_memory64_set).
		  (#multipleMemories -> #wasmtime_config_wasm_multi_memory_set).
		  (#multipleValues -> #wasmtime_config_wasm_multi_value_set).
		  (#referenceTypes -> #wasmtime_config_wasm_reference_types_set).
		  (#relaxedSimd -> #wasmtime_config_wasm_relaxed_simd_set).
		  (#relaxedSimdDeterministic -> #wasmtime_config_wasm_relaxed_simd_deterministic_set).
		  (#simd -> #wasmtime_config_wasm_simd_set).
		  (#tailCalls -> #wasmtime_config_wasm_tail_call_set).
		  (#threads -> #wasmtime_config_wasm_threads_set).
		  (#wideArithmetic -> #wasmtime_config_wasm_wide_arithmetic_set) } asDictionary
]

{ #category : 'accessing' }
WasmConfiguration >> disable: aFeature [

	self feature: aFeature put: false
]

{ #category : 'accessing' }
WasmConfiguration >> enable: aFeature [
	"Let modules use a proposal of WebAssembly, one of those in WasmConfiguration class>>#features."

	self feature: aFeature put: true
]

{ #category : 'private' }
WasmConfiguration >> feature: aFeature put: aBoolean [

	(self class features includesKey: aFeature) ifFalse: [
			WasmError signal: ('There is no feature named {1}. There are {2}.' format: {
						 aFeature.
						 (', ' join: self class features keys sorted) }) ].
	features at: aFeature put: aBoolean
]

{ #category : 'accessing' }
WasmConfiguration >> features [

	^ features
]

{ #category : 'private' }
WasmConfiguration >> hostStackSize [
	"The code of a module runs on a stack of its own. A function of Pharo that it calls runs there too, with the virtual machine under it, and needs this much after the module used its part."

	^ 4 * 1024 * 1024
]

{ #category : 'initialization' }
WasmConfiguration >> initialize [

	super initialize.
	stackSize := 1024 * 1024.
	isMetered := true.
	isOptimized := true.
	features := Dictionary new
]

{ #category : 'accessing' }
WasmConfiguration >> isMetered [

	^ isMetered
]

{ #category : 'accessing' }
WasmConfiguration >> isMetered: aBoolean [
	"With false, the code does not count what it executes. It runs faster, but nothing stops it before its end: there is no fuel and no time limit, and the whole image waits. Use it only for a module that you trust."

	isMetered := aBoolean
]

{ #category : 'accessing' }
WasmConfiguration >> isOptimized [

	^ isOptimized
]

{ #category : 'accessing' }
WasmConfiguration >> isOptimized: aBoolean [
	"With false, a module is compiled faster and runs slower."

	isOptimized := aBoolean
]

{ #category : 'converting' }
WasmConfiguration >> newNativeFrom: aLibrary [
	"A new wasm_config_t. The engine takes it and frees it. The asynchronous part of the component model stays off: the C API of Wasmtime ends the whole process when it meets one of its values."

	| native |
	native := aLibrary safeConfiguration.
	self
		set: #wasmtime_config_concurrency_support_set
		of: native
		to: 0
		from: aLibrary.
	self
		set: #wasmtime_config_consume_fuel_set
		of: native
		to: isMetered asBit
		from: aLibrary.
	self
		set: #wasmtime_config_async_stack_size_set
		of: native
		to: stackSize + self hostStackSize
		from: aLibrary.
	self
		set: #wasmtime_config_max_wasm_stack_set
		of: native
		to: stackSize
		from: aLibrary.
	self
		set: #wasmtime_config_cranelift_opt_level_set
		of: native
		to: isOptimized asBit
		from: aLibrary.
	features keysAndValuesDo: [ :feature :isEnabled |
			self
				set: (self class features at: feature)
				of: native
				to: isEnabled asBit
				from: aLibrary ].
	^ native
]

{ #category : 'private' }
WasmConfiguration >> set: aName of: aNative to: aNumber from: aLibrary [

	aLibrary call: aName with: {
			aNative.
			aNumber }
]

{ #category : 'accessing' }
WasmConfiguration >> stackSize [

	^ stackSize
]

{ #category : 'accessing' }
WasmConfiguration >> stackSize: aNumber [
	"How many bytes of stack the code of a module may use, before it is stopped with a WasmTrap whose code is #stackOverflow."

	stackSize := aNumber
]
