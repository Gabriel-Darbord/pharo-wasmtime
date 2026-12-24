"
I own a wasmtime_val_t that holds a reference, and the memory that it is in. Wasmtime keeps the object of the module until I am released, even when the store is gone before me.

I am made by WasmReference. Example:

	WasmReferenceHandle new isOpen ""false""
"
Class {
	#name : 'WasmReferenceHandle',
	#superclass : 'WasmHandle',
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'private' }
WasmReferenceHandle >> free: anAddress [

	super free: anAddress.
	anAddress free
]
