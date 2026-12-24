"
I am a program that somebody published as a WebAssembly module, used from Pharo. My subclasses say where it comes from, under which licence, and what it does.

I download the module when asked, in one version, and check its SHA-256. The first use compiles it, which takes up to some seconds. I keep the compiled code beside the module, so that it is ready at once the next time.

The program gets only what a method of mine gives it. It has a limit of time and of memory.

Example:

	WasmQuickJS new download.
	WasmQuickJS new valueOf: '6 * 7' ""42""

Instance variables:
- timeLimit: the Duration that one run can take
- memoryLimit: how many bytes the program can use
"
Class {
	#name : 'WasmPublishedModule',
	#superclass : 'WasmArchiveDownloader',
	#instVars : [
		'timeLimit',
		'memoryLimit'
	],
	#classInstVars : [
		'module'
	],
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'testing' }
WasmPublishedModule class >> isAbstract [

	^ self == WasmPublishedModule
]

{ #category : 'accessing' }
WasmPublishedModule class >> module [
	"The module, or nil when it is not loaded, or was loaded before the image was started again."

	^ module ifNotNil: [ :loaded | loaded isOpen ifTrue: [ loaded ] ]
]

{ #category : 'accessing' }
WasmPublishedModule class >> module: aModule [

	module := aModule
]

{ #category : 'loading' }
WasmPublishedModule >> compile [
	"Compile the module, and keep the code for the next time."

	| module |
	self file exists ifFalse: [
			self errorClass signal: ('{1} is not in {2}. Download it with: {3} new download.' format: {
						 self name.
						 directory fullName.
						 self class name }) ].
	module := self moduleClass fromFile: self file.
	module saveCompiledTo: self compiledFile.
	^ module
]

{ #category : 'accessing' }
WasmPublishedModule >> compiledFile [

	^ directory / ('{1}-{2}-wasmtime-{3}.cwasm' format: {
			   self name.
			   self version.
			   WasmLibrary version })
]

{ #category : 'accessing' }
WasmPublishedModule >> file [

	^ directory / ('{1}-{2}.wasm' format: {
			   self name.
			   self version })
]

{ #category : 'initialization' }
WasmPublishedModule >> initialize [

	super initialize.
	directory := FileLocator localDirectory asFileReference / 'wasmtime' / 'modules'.
	timeLimit := 30 seconds.
	memoryLimit := 256 * 1024 * 1024
]

{ #category : 'downloading' }
WasmPublishedModule >> install: aFile [
	"Check the file, and keep the module that is in it."

	| bytes |
	self check: aFile.
	bytes := self moduleIn: (aFile binaryReadStreamDo: [ :stream | stream upToEnd ]).
	self compiledFile ensureDelete.
	self file ensureDelete.
	self file parent ensureCreateDirectory.
	self file binaryWriteStreamDo: [ :stream | stream nextPutAll: bytes ].
	self class module: nil.
	^ self file
]

{ #category : 'accessing' }
WasmPublishedModule >> memoryLimit: aNumber [

	memoryLimit := aNumber
]

{ #category : 'loading' }
WasmPublishedModule >> module [
	"The module, ready to run. The image keeps it."

	^ self class module ifNil: [
			  | loaded |
			  loaded := self readCompiled ifNil: [ self compile ].
			  self class module: loaded.
			  loaded ]
]

{ #category : 'private' }
WasmPublishedModule >> moduleClass [

	^ WasmModule
]

{ #category : 'private' }
WasmPublishedModule >> moduleIn: aByteArray [
	"The bytes of the module in the file that was downloaded."

	^ aByteArray
]

{ #category : 'accessing' }
WasmPublishedModule >> name [
	"The name of the program."

	^ self subclassResponsibility
]

{ #category : 'running' }
WasmPublishedModule >> newStore [
	"A store of the engine that compiled my module. It can be another one than the default, when the library was changed since."

	^ (WasmStore on: self module engine)
		  timeLimit: timeLimit;
		  memoryLimit: memoryLimit;
		  yourself
]

{ #category : 'loading' }
WasmPublishedModule >> readCompiled [
	"The module from the code that I kept, or nil. The code can be for another processor, when several computers share the folder."

	self compiledFile exists ifFalse: [ ^ nil ].
	^ [ self moduleClass fromCompiledFile: self compiledFile ]
		  on: WasmModuleError
		  do: [ :error | nil ]
]

{ #category : 'running' }
WasmPublishedModule >> run: aProgram [
	"Run the program with what the WasmProgram gives. When it ends with an error, signal what it wrote about it."

	| run |
	aProgram name: self name.
	run := self module run: aProgram in: self newStore.
	run isSuccess ifFalse: [
			self errorClass signal: ('{1} ended with the status {2}. {3}' format: {
						 self name.
						 run status.
						 run errorText }) ].
	^ run
]

{ #category : 'accessing' }
WasmPublishedModule >> timeLimit: aDuration [

	timeLimit := aDuration
]

{ #category : 'accessing' }
WasmPublishedModule >> version [

	^ self subclassResponsibility
]
