"
There is no Wasmtime library where I looked. My message names the places.

Example:

	[ WasmLibrary find ] on: WasmLibraryNotFoundError do: [ WasmDownloader new download ]
"
Class {
	#name : 'WasmLibraryNotFoundError',
	#superclass : 'WasmLibraryError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
