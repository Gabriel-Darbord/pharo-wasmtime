"
I translate, shorten and bundle JavaScript and TypeScript with esbuild, which is written in Go.

Example:

	WasmEsbuild new download.
	WasmEsbuild new minify: 'let  answer = 6 * 7 ; alert( answer )'. ""'let answer=42;alert(answer);
'""
	WasmEsbuild new translate: 'let n: number = 1' ""'let n = 1;
'""

To bundle a file with those that it imports, I give the program the folder of the file, which it can only read:

	WasmEsbuild new bundle: '/path/to/main.js' asFileReference

Origin: https://github.com/evanw/esbuild, the package @esbuild/wasi-preview1 of npm. Licence: MIT.
"
Class {
	#name : 'WasmEsbuild',
	#superclass : 'WasmPublishedModule',
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'accessing' }
WasmEsbuild >> archiveName [

	^ 'wasi-preview1-{1}.tgz' format: { self version }
]

{ #category : 'translating' }
WasmEsbuild >> bundle: aFile [
	"Put a file of JavaScript or TypeScript and all that it imports in one text. The program can read the folder of the file, which is all that it sees of the disk."

	| file |
	file := aFile asFileReference.
	^ (self run: (WasmProgram new
			    readFolder: file parent as: '/';
			    arguments: {
					    '--bundle'.
					    ('/' , file basename) };
			    yourself)) outputText
]

{ #category : 'accessing' }
WasmEsbuild >> checksum [

	^ '0a916cb5b960a6d58507ef930892b43bc1ac444d96cd4eda242d4abe85eb4fc3'
]

{ #category : 'translating' }
WasmEsbuild >> minify: aString [
	"The same JavaScript, as short as possible."

	^ self transform: aString with: #( '--minify' )
]

{ #category : 'private' }
WasmEsbuild >> moduleIn: aByteArray [

	^ (WasmTarArchive fromCompressed: aByteArray)
		  fileNamed: 'package/esbuild.wasm'
		  ifAbsent: [ self errorClass signal: 'The package of esbuild does not hold the module.' ]
]

{ #category : 'accessing' }
WasmEsbuild >> name [

	^ 'esbuild'
]

{ #category : 'private' }
WasmEsbuild >> transform: aString with: someArguments [
	"The program reads its input when it gets the name of no file."

	^ (self run: (WasmProgram new
			    inputText: aString;
			    arguments: someArguments;
			    yourself)) outputText
]

{ #category : 'translating' }
WasmEsbuild >> translate: aString [
	"JavaScript from TypeScript."

	^ self transform: aString with: #( '--loader=ts' )
]

{ #category : 'accessing' }
WasmEsbuild >> url [

	^ 'https://registry.npmjs.org/@esbuild/wasi-preview1/-/{1}' format: { self archiveName }
]

{ #category : 'accessing' }
WasmEsbuild >> version [

	^ '0.28.2'
]
