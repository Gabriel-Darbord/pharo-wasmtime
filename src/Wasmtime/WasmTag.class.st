"
I am a tag of a module, which tells one kind of its exceptions from the others. I have no value: I am there to be given to another module, with WasmImports.

Example:

	((WasmModule fromText: '(module (tag (export ""failure"") (param i32)))') instantiate at: 'failure') type
"
Class {
	#name : 'WasmTag',
	#superclass : 'WasmExtern',
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'accessing' }
WasmTag class >> kind [

	^ 5
]

{ #category : 'accessing' }
WasmTag >> kindName [

	^ 'tag'
]
