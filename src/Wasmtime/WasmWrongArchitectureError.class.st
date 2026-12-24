"
The library was built for another system or another processor than those of this VM.

Example, on a Mac:

	(WasmLibrary on: '/tmp/libwasmtime.so') open
"
Class {
	#name : 'WasmWrongArchitectureError',
	#superclass : 'WasmLibraryError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
