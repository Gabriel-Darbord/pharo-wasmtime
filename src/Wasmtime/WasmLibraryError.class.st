"
The native library of Wasmtime cannot be used. My message says why, and what to do.

Example:

	[ WasmRuntime current ] on: WasmLibraryError do: [ :error | WasmDownloader new download ]
"
Class {
	#name : 'WasmLibraryError',
	#superclass : 'WasmError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
