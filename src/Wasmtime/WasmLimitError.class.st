"
Something needs more than its store allows: more memory, larger tables, or more instances. See the protocol 'limits' of WasmStore.

A module that asks for more memory while it runs does not get this error. The instruction memory.grow answers -1 to the module, as WebAssembly says, and the module decides what to do.

Example:

	| store |
	store := WasmStore new memoryLimit: 1024 * 1024; yourself.
	[ (WasmModule fromText: '(module (memory 100))') instantiateIn: store ]
		on: WasmLimitError
		do: [ :error | error messageText ]
"
Class {
	#name : 'WasmLimitError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
