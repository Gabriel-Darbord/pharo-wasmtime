"
The bytes or the text are not a valid module. My message says where the mistake is.

Example:

	[ WasmModule fromText: '(module (func (result i32)))' ]
		on: WasmModuleError
		do: [ :error | error messageText ]
"
Class {
	#name : 'WasmModuleError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
