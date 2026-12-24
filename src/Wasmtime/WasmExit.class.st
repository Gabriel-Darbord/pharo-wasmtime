"
A WASI program ended itself, with a status. The status 0 says that all went well.

WasmModule>>#run: and WasmComponent>>#run: catch me and give the status in their result. You only see me when you call the function of the program yourself.

Example:

	| program |
	program := (WasmModule fromText: '(module
		(import ""wasi_snapshot_preview1"" ""proc_exit"" (func $exit (param i32)))
		(memory (export ""memory"") 0)
		(func (export ""_start"") i32.const 3 call $exit))') instantiateWith: [ :given | given addProgram: WasmProgram new ].
	[ (program at: '_start') value ] on: WasmExit do: [ :exit | exit status ] ""3""

Instance variables:
- status: a number from 0 to 4294967295, below 256 in most programs. A program that ends with -1 gives the largest one
"
Class {
	#name : 'WasmExit',
	#superclass : 'WasmError',
	#instVars : [
		'status'
	],
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}

{ #category : 'testing' }
WasmExit >> isSuccess [

	^ status = 0
]

{ #category : 'accessing' }
WasmExit >> status [

	^ status
]

{ #category : 'accessing' }
WasmExit >> status: aNumber [

	status := aNumber.
	self messageText: ('The program ended itself with the status {1}.' format: { aNumber })
]
