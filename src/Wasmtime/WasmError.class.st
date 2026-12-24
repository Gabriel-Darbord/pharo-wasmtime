"
I am the superclass of the errors that this library signals. Catch me to catch them all.

Example:

	[ WasmModule fromText: '(module' ]
		on: WasmError
		do: [ :error | error messageText ]

An error signalled by a Pharo block that a module calls is not changed into one of mine: it comes out as it is.
"
Class {
	#name : 'WasmError',
	#superclass : 'Error',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
