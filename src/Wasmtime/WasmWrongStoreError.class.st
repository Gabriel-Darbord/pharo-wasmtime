"
A function, a memory, a table, a global or a reference of one store is used with another store. Wasmtime ends the process for some of these mistakes, so I am signalled before it sees them.

Example:

	| module function |
	module := WasmModule fromText: '(module (func (export ""f"")) (table (export ""t"") 1 funcref))'.
	function := module instantiate at: 'f'.
	[ (module instantiate at: 't') at: 0 put: function ]
		on: WasmWrongStoreError
		do: [ :error | error messageText ]
"
Class {
	#name : 'WasmWrongStoreError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
