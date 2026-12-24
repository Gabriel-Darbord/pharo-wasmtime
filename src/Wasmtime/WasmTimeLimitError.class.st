"
A call into a module took longer than its store allows, and was stopped. The instance can be called again, but its memory is as the module left it, perhaps in the middle of a change.

Example:

	| store instance |
	store := WasmStore new timeLimit: 100 milliSeconds; yourself.
	instance := (WasmModule fromText: '(module (func (export ""f"") (loop (br 0))))') instantiateIn: store.
	[ (instance at: 'f') value ] on: WasmTimeLimitError do: [ :error | error messageText ]
"
Class {
	#name : 'WasmTimeLimitError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
