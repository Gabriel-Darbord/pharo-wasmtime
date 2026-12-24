"
I am what WebAssembly can run, checked and compiled for this computer: a WasmModule or a WasmComponent. I hold code and no state.

My subclasses are read in the same way: from bytes, from a text, from a file, or from a file that was compiled before. WebAssembly has the same text form and the same first bytes for both, so I look which one I got, and say so when it is the other one.

To compile takes time for a large file, and the image waits. Do it once and keep the result:

	| file |
	file := FileLocator temp / 'empty.cwasm'.
	(WasmModule fromText: '(module)') saveCompiledTo: file.
	WasmModule fromCompiledFile: file

Read only compiled files that you made yourself. They hold code of the processor, and nothing checks what it does.

My memory of C is freed when I am garbage collected, or with #close. After the image is started again, I signal a WasmClosedError.

Instance variables:
- engine: the WasmEngine that compiled me
- handle: what C has for me
"
Class {
	#name : 'WasmCode',
	#superclass : 'Object',
	#instVars : [
		'engine',
		'handle'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'converting' }
WasmCode class >> bytesFromEncodedText: aByteArray library: aLibrary [
	"The same, for a text in UTF-8. Wasmtime checks the encoding."

	^ aLibrary withBytes: aByteArray do: [ :text |
			  aLibrary takeBytesFrom: [ :result |
					  aLibrary
						  check: #wasmtime_wat2wasm
						  with: {
								  text.
								  aByteArray size.
								  result }
						  orSignal: WasmModuleError ] ]
]

{ #category : 'converting' }
WasmCode class >> bytesFromText: aString [
	"Translate a text to the binary form of WebAssembly."

	^ self bytesFromEncodedText: aString utf8Encoded library: WasmRuntime current library
]

{ #category : 'private' }
WasmCode class >> bytesOfFile: aFile [

	^ aFile asFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'instance creation' }
WasmCode class >> fromBytes: aByteArray [
	"The binary form of WebAssembly. A WasmModuleError says what is wrong with it."

	^ self fromBytes: aByteArray engine: WasmEngine default
]

{ #category : 'instance creation' }
WasmCode class >> fromBytes: aByteArray engine: anEngine [

	((self isBinary: aByteArray) and: [ (self isComponent: aByteArray) ~= self isForComponents ]) ifTrue: [ self refuseOther ].
	^ self on: (self read: aByteArray with: self functionToCompile engine: anEngine) engine: anEngine
]

{ #category : 'instance creation' }
WasmCode class >> fromCompiledBytes: aByteArray engine: anEngine [
	"The same rule holds as for #fromCompiledFile:."

	((self isCompiled: aByteArray) and: [ (self isCompiledComponent: aByteArray) ~= self isForComponents ]) ifTrue: [
		self refuseOther ].
	^ self on: (self read: aByteArray with: self functionToReadCompiled engine: anEngine) engine: anEngine
]

{ #category : 'instance creation' }
WasmCode class >> fromCompiledFile: aFile [
	"What #saveCompiledTo: wrote. Give me only files that you trust: they hold code of the processor, and nothing checks what it does.
	A file of another version of Wasmtime, or for another processor, is refused with a WasmModuleError."

	^ self fromCompiledBytes: (self bytesOfFile: aFile) engine: WasmEngine default
]

{ #category : 'instance creation' }
WasmCode class >> fromFile: aFile [
	"A file in the binary form or in the text form."

	^ self fromFile: aFile engine: WasmEngine default
]

{ #category : 'instance creation' }
WasmCode class >> fromFile: aFile engine: anEngine [

	| bytes |
	bytes := self bytesOfFile: aFile.
	(self isBinary: bytes) ifFalse: [ bytes := self bytesFromEncodedText: bytes library: anEngine library ].
	^ self fromBytes: bytes engine: anEngine
]

{ #category : 'instance creation' }
WasmCode class >> fromText: aString [
	"The text form of WebAssembly."

	^ self fromBytes: (self bytesFromText: aString)
]

{ #category : 'instance creation' }
WasmCode class >> fromText: aString engine: anEngine [

	^ self fromBytes: (self bytesFromEncodedText: aString utf8Encoded library: anEngine library) engine: anEngine
]

{ #category : 'private' }
WasmCode class >> functionToCompile [
	"The function of C that compiles bytes."

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmCode class >> functionToReadCompiled [
	"The function of C that reads what was compiled before."

	^ self subclassResponsibility
]

{ #category : 'testing' }
WasmCode class >> isAbstract [

	^ self == WasmCode
]

{ #category : 'testing' }
WasmCode class >> isBinary: aByteArray [

	^ aByteArray beginsWith: #[ 0 97 115 109 ]
]

{ #category : 'testing' }
WasmCode class >> isCompiled: aByteArray [
	"Wasmtime writes a file of the format ELF, with a system number of its own."

	^ (aByteArray beginsWith: #[ 16r7F 16r45 16r4C 16r46 ]) and: [ aByteArray size > 64 and: [ (aByteArray at: 8) = 200 ] ]
]

{ #category : 'testing' }
WasmCode class >> isCompiledComponent: aByteArray [
	"The second bit of the flags of the file."

	^ ((aByteArray at: 49) bitAnd: 2) ~= 0
]

{ #category : 'testing' }
WasmCode class >> isComponent: aByteArray [
	"The first bytes of a module and of a component are the same, up to the number of the layer."

	^ (self isBinary: aByteArray) and: [ aByteArray size >= 8 and: [ (aByteArray at: 7) = 1 ] ]
]

{ #category : 'testing' }
WasmCode class >> isForComponents [

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmCode class >> on: anAddress engine: anEngine [

	^ self new
		  address: anAddress engine: anEngine;
		  yourself
]

{ #category : 'private' }
WasmCode class >> read: aByteArray with: aName engine: anEngine [
	"The address of what C made from the bytes."

	^ anEngine library withBytes: aByteArray do: [ :bytes |
			  anEngine library allocate: 8 during: [ :result |
					  anEngine library
						  check: aName
						  with: {
								  anEngine address.
								  bytes.
								  aByteArray size.
								  result }
						  orSignal: WasmModuleError.
					  result pointerAtOffset: 0 ] ]
]

{ #category : 'private' }
WasmCode class >> refuseOther [
	"I got what my sibling reads."

	self subclassResponsibility
]

{ #category : 'accessing' }
WasmCode >> address [

	^ handle address
]

{ #category : 'initialization' }
WasmCode >> address: anAddress engine: anEngine [

	engine := anEngine.
	handle := engine runtime
		          own: anAddress
		          releasedBy: self functionToRelease
		          named: self kindName
		          for: self.
	self readTypes
]

{ #category : 'releasing' }
WasmCode >> close [
	"Free my memory of C now. My instances go on."

	handle release
]

{ #category : 'saving' }
WasmCode >> compiledBytes [
	"The code of the processor that I was compiled to. See WasmCode class>>#fromCompiledFile:."

	^ self library takeBytesFrom: [ :vector |
			  self library
				  check: self functionToSave
				  with: {
						  self address.
						  vector }
				  orSignal: WasmModuleError ]
]

{ #category : 'accessing' }
WasmCode >> engine [

	^ engine
]

{ #category : 'private' }
WasmCode >> functionToRelease [
	"The function of C that frees me."

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmCode >> functionToSave [
	"The function of C that writes what I was compiled to."

	^ self subclassResponsibility
]

{ #category : 'instantiating' }
WasmCode >> importsIn: aStore [
	"What collects what I get."

	self subclassResponsibility
]

{ #category : 'instantiating' }
WasmCode >> instantiate [
	"A new instance in a store of its own, with the limits of a new WasmStore. It gets nothing: a WasmLinkError says what is missing when I need something."

	^ self instantiateIn: (WasmStore on: engine)
]

{ #category : 'instantiating' }
WasmCode >> instantiateIn: aStore [

	^ self instantiateIn: aStore with: [ :none |  ]
]

{ #category : 'instantiating' }
WasmCode >> instantiateIn: aStore with: aBlock [

	| given |
	given := self importsIn: aStore.
	aBlock value: given.
	^ given instantiate: self
]

{ #category : 'instantiating' }
WasmCode >> instantiateWith: aBlock [
	"A new instance in a store of its own. The block gets the WasmImports or the WasmComponentImports, and says there what I get."

	^ self instantiateIn: (WasmStore on: engine) with: aBlock
]

{ #category : 'testing' }
WasmCode >> isOpen [

	^ handle isOpen
]

{ #category : 'accessing' }
WasmCode >> kindName [
	"What I am, in one word."

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmCode >> library [

	^ engine library
]

{ #category : 'initialization' }
WasmCode >> readTypes [
	"Read what I need and what I give."

	self subclassResponsibility
]

{ #category : 'saving' }
WasmCode >> saveCompiledTo: aFile [
	"Keep what the compilation gave. #fromCompiledFile: of my class reads it in a moment. The file takes its name when it is whole, because half of it must never be run."

	| file part |
	file := aFile asFileReference.
	part := file parent / (file basename , '.part').
	part ensureDelete.
	part binaryWriteStreamDo: [ :stream | stream nextPutAll: self compiledBytes ].
	file ensureDelete.
	part moveTo: file
]
