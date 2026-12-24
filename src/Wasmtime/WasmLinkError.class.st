"
A module cannot be instantiated with what it was given: an import is missing, or has another type.

Example:

	[ (WasmModule fromText: '(module (import ""env"" ""log"" (func (param i32))))') instantiate ]
		on: WasmLinkError
		do: [ :error | error messageText ]
"
Class {
	#name : 'WasmLinkError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
