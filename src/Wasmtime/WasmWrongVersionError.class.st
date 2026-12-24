"
The library is another version of Wasmtime than the one this binding is written for. It is refused, because the layout of the structures of C can change between two versions, and a wrong layout can end the VM. My message names both versions.

Example, where version 51 is installed:

	(WasmLibrary on: '/opt/wasmtime-51/lib/libwasmtime.dylib') open
"
Class {
	#name : 'WasmWrongVersionError',
	#superclass : 'WasmLibraryError',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
