"
I read WebAssembly with wasm-tools, a program written in Rust. So a tool for WebAssembly runs in WebAssembly.

Example, the text form of a module in binary form:

	WasmTools new download.
	WasmTools new textOf: #[ 0 97 115 109 1 0 0 0 ] ""'(module)
'""

#scriptFrom: translates a script of the WebAssembly test suite. The package Wasmtime-Development runs the suite with it.

Origin: https://github.com/bytecodealliance/wasm-tools, the archive for wasm32-wasip1 of its releases. Licence: Apache 2.0 with the LLVM exception, Apache 2.0, or MIT, as you prefer.
"
Class {
	#name : 'WasmTools',
	#superclass : 'WasmPublishedModule',
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'accessing' }
WasmTools >> archiveName [

	^ 'wasm-tools-{1}-wasm32-wasip1.tar.gz' format: { self version }
]

{ #category : 'accessing' }
WasmTools >> checksum [

	^ '0630ca1e849e59ef5bb1d977e83e75029f9cc0748d548521f6668be7db918462'
]

{ #category : 'private' }
WasmTools >> moduleIn: aByteArray [

	| path |
	path := 'wasm-tools-{1}-wasm32-wasip1/wasm-tools.wasm' format: { self version }.
	^ (WasmTarArchive fromCompressed: aByteArray)
		  fileNamed: path
		  ifAbsent: [ self errorClass signal: 'The archive of wasm-tools does not hold the module.' ]
]

{ #category : 'accessing' }
WasmTools >> name [

	^ 'wasm-tools'
]

{ #category : 'reading' }
WasmTools >> scriptFrom: aFile in: aFolder [
	"Translate a script of the WebAssembly test suite, a file .wast. Answer its commands, and write the modules that they name in the folder."

	| file |
	file := aFile asFileReference.
	^ STONJSON fromString: (self run: (WasmProgram new
				    readFolder: file parent as: '/source';
				    writeFolder: aFolder as: '/target';
				    arguments: {
						    'json-from-wast'.
						    '--pretty'.
						    '--wasm-dir'.
						    '/target'.
						    ('/source/' , file basename) };
				    outputLimit: 256 * 1024 * 1024;
				    yourself)) outputText
]

{ #category : 'reading' }
WasmTools >> textOf: aByteArray [
	"The text form of a module, from its binary form."

	^ (self run: (WasmProgram new
			    input: aByteArray;
			    arguments: #( 'print' '-' );
			    yourself)) outputText
]

{ #category : 'accessing' }
WasmTools >> url [

	^ 'https://github.com/bytecodealliance/wasm-tools/releases/download/v{1}/{2}' format: {
			  self version.
			  self archiveName }
]

{ #category : 'accessing' }
WasmTools >> version [

	^ '1.264.0'
]
