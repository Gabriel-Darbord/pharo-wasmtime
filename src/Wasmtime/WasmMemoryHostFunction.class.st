"
I am a function of Pharo whose block gets the memory of the module that calls it, before the other arguments. Modules give their strings and structures as addresses in this memory. It is the one that the module exports under the name 'memory', as compilers do.

Example:

	| module |
	module := WasmModule fromText: '(module
		(import ""env"" ""print"" (func $print (param i32 i32)))
		(memory (export ""memory"") 1)
		(data (i32.const 8) ""hello"")
		(func (export ""run"") (call $print (i32.const 8) (i32.const 5))))'.
	((module instantiateWith: [ :given |
		given at: 'env' at: 'print' withMemoryDo: [ :memory :offset :size |
			Transcript show: (memory stringAt: offset size: size); cr ] ]) at: 'run') value
"
Class {
	#name : 'WasmMemoryHostFunction',
	#superclass : 'WasmHostFunction',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'accessing' }
WasmMemoryHostFunction >> argumentCount [

	^ super argumentCount + 1
]

{ #category : 'private' }
WasmMemoryHostFunction >> memoryOf: aCaller in: aStore [

	| library |
	library := aStore library.
	^ library allocate: ExternSize during: [ :extern |
			  library withCString: 'memory' do: [ :name |
					  (library test: #wasmtime_caller_export_get with: {
							   aCaller.
							   name.
							   6.
							   extern }) ifFalse: [
						  WasmLinkError signal:
							  'The module called a function that needs its memory, and exports no memory under the name ''memory''.' ] ].
			  WasmExtern in: aStore readFrom: extern ]
]

{ #category : 'values' }
WasmMemoryHostFunction >> readArgumentsAt: anAddress caller: aCaller in: aStore [

	^ { (self memoryOf: aCaller in: aStore) } , (super readArgumentsAt: anAddress caller: aCaller in: aStore)
]
