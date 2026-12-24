"
I am one function on the stack of a module when it trapped.

Example:

	| instance |
	instance := (WasmModule fromText: '(module (func $fail (export ""fail"") unreachable))') instantiate.
	[ (instance at: 'fail') value ]
		on: WasmTrap
		do: [ :trap | trap frames first functionName ] ""'fail'""

Instance variables:
- functionIndex: the number of the function in its module, the imported ones counted
- functionName: its name in the module, or nil when the module has no names
- moduleName: the name of the module, or nil
- moduleOffset: where the instruction is in the bytes of the module
- functionOffset: where the instruction is in the bytes of the function
"
Class {
	#name : 'WasmFrame',
	#superclass : 'Object',
	#instVars : [
		'functionIndex',
		'functionName',
		'moduleName',
		'moduleOffset',
		'functionOffset'
	],
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}

{ #category : 'instance creation' }
WasmFrame class >> readFrom: anAddress library: aLibrary [
	"Copy a wasm_frame_t."

	^ self new
		  readFrom: anAddress library: aLibrary;
		  yourself
]

{ #category : 'accessing' }
WasmFrame >> functionIndex [

	^ functionIndex
]

{ #category : 'accessing' }
WasmFrame >> functionName [

	^ functionName
]

{ #category : 'accessing' }
WasmFrame >> functionOffset [

	^ functionOffset
]

{ #category : 'accessing' }
WasmFrame >> moduleName [

	^ moduleName
]

{ #category : 'accessing' }
WasmFrame >> moduleOffset [

	^ moduleOffset
]

{ #category : 'printing' }
WasmFrame >> printOn: aStream [
	"Such as: divide (function 3) at 16r4F in calculator"

	functionName ifNotNil: [ aStream << functionName << ' ' ].
	aStream << '(function ' << functionIndex asString << ') at 16r' << (moduleOffset printStringBase: 16).
	moduleName ifNotNil: [ aStream << ' in ' << moduleName ]
]

{ #category : 'initialization' }
WasmFrame >> readFrom: anAddress library: aLibrary [

	functionIndex := aLibrary call: #wasm_frame_func_index with: { anAddress }.
	functionOffset := aLibrary call: #wasm_frame_func_offset with: { anAddress }.
	moduleOffset := aLibrary call: #wasm_frame_module_offset with: { anAddress }.
	functionName := self stringOrNilAt: (aLibrary call: #wasmtime_frame_func_name with: { anAddress }) library: aLibrary.
	moduleName := self stringOrNilAt: (aLibrary call: #wasmtime_frame_module_name with: { anAddress }) library: aLibrary
]

{ #category : 'private' }
WasmFrame >> stringOrNilAt: anAddress library: aLibrary [

	^ anAddress isNull ifFalse: [ aLibrary stringOfVector: anAddress ]
]
