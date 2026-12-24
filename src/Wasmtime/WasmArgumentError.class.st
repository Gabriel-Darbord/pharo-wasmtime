"
A Pharo object cannot become a value of the type that WebAssembly needs, or there are too many or too few of them. It is signalled before the module runs.

Example:

	| instance |
	instance := (WasmModule fromText: '(module (func (export ""half"") (param i32) (result i32) (i32.div_u (local.get 0) (i32.const 2))))') instantiate.
	[ (instance at: 'half') value: 'forty' ]
		on: WasmArgumentError
		do: [ :error | error messageText ] ""'forty' is not a value of type i32.""
"
Class {
	#name : 'WasmArgumentError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
