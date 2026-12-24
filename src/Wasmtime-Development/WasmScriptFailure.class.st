"
An assertion of the test suite does not hold.

Example:

	[ WasmScriptFailure signal: 'The module trapped.' ]
		on: WasmScriptFailure
		do: [ :failure | failure messageText ]
"
Class {
	#name : 'WasmScriptFailure',
	#superclass : 'Error',
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}
