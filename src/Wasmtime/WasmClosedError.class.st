"
Something is used after it was closed, or after the image was saved and started again. The memory of C behind it is gone.

Example:

	| module |
	module := WasmModule fromText: '(module)'.
	module close.
	[ module instantiate ] on: WasmClosedError do: [ :error | error messageText ]
"
Class {
	#name : 'WasmClosedError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
