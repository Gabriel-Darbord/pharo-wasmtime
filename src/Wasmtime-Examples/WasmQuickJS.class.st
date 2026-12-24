"
I run JavaScript with QuickJS-ng, a small engine written in C. The script can touch nothing of the image or the computer.

Example:

	WasmQuickJS new download.
	WasmQuickJS new valueOf: '[1, 2, 3].map(x => x * x)'. ""#(1 4 9)""
	WasmQuickJS new evaluate: 'print(""hello"")' ""'hello
'""

Each script begins in a new engine, and remembers nothing of the one before.

Origin: https://github.com/quickjs-ng/quickjs, the file qjs-wasi.wasm of its releases. Licence: MIT.
"
Class {
	#name : 'WasmQuickJS',
	#superclass : 'WasmPublishedModule',
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'accessing' }
WasmQuickJS >> archiveName [

	^ 'qjs-wasi.wasm'
]

{ #category : 'accessing' }
WasmQuickJS >> checksum [

	^ '2c218412cb8b17e46ee91bea7556ec38f5b9b6bd6312fddd3ceeed14aa71eaaa'
]

{ #category : 'evaluating' }
WasmQuickJS >> evaluate: aString [
	"Run a script, and answer what it printed. When the script signals an error, a WasmError gives its text."

	^ (self run: (WasmProgram new
			    arguments: {
					    '--eval'.
					    aString };
			    yourself)) outputText
]

{ #category : 'accessing' }
WasmQuickJS >> name [

	^ 'quickjs'
]

{ #category : 'accessing' }
WasmQuickJS >> url [

	^ 'https://github.com/quickjs-ng/quickjs/releases/download/v{1}/{2}' format: {
			  self version.
			  self archiveName }
]

{ #category : 'evaluating' }
WasmQuickJS >> valueOf: anExpression [
	"The value of an expression of JavaScript: a number, a string, a boolean, nil, an array or a dictionary. It comes to Pharo as JSON."

	^ STONJSON fromString: (self evaluate: ('print(JSON.stringify(({1})))' format: { anExpression }))
]

{ #category : 'accessing' }
WasmQuickJS >> version [

	^ '0.18.0'
]
