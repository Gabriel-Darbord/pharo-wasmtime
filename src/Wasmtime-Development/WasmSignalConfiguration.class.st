"
I am the configuration that must never be used in an image with work in it: Wasmtime finds traps with the signals of the processor, as it does by default. The VM catches the same signals, and can end. I exist to show that, in a process of its own: see WasmSurvivalCheck.

	WasmSurvivalCheck new runWithSignals
"
Class {
	#name : 'WasmSignalConfiguration',
	#superclass : 'WasmConfiguration',
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'private' }
WasmSignalConfiguration >> newNativeFrom: aLibrary [

	| native |
	native := super newNativeFrom: aLibrary.
	self
		set: #wasmtime_config_signals_based_traps_set
		of: native
		to: 1
		from: aLibrary.
	^ native
]
