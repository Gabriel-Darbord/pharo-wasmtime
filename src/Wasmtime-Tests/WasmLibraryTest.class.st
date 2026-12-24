"
I check how the library is found, and what is said when it is absent, built for another system, or of another version.

	WasmLibraryTest suite run

Instance variables:
- path: the path of the user before the test
- variable: the environment variable before the test
- directory: a directory in memory
"
Class {
	#name : 'WasmLibraryTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'path',
		'variable',
		'directory'
	],
	#category : 'Wasmtime-Tests-Library',
	#package : 'Wasmtime-Tests',
	#tag : 'Library'
}

{ #category : 'asserting' }
WasmLibraryTest >> assert: aText includesAll: parts [

	parts do: [ :part | self assert: (aText includesSubstring: part) description: aText , ' lacks ' , part ]
]

{ #category : 'running' }
WasmLibraryTest >> setUp [

	super setUp.
	path := WasmLibrary path.
	variable := OSEnvironment current at: WasmLibrary variableName ifAbsent: [ nil ].
	directory := FileSystem memory workingDirectory
]

{ #category : 'running' }
WasmLibraryTest >> tearDown [

	WasmLibrary path: path.
	variable
		ifNil: [ OSEnvironment current removeKey: WasmLibrary variableName ]
		ifNotNil: [ OSEnvironment current at: WasmLibrary variableName put: variable ].
	super tearDown
]

{ #category : 'tests' }
WasmLibraryTest >> testAnotherVersionIsRefused [
	"Both versions are named."

	| library |
	library := self needLibrary library.
	self
		should: [ (WasmLibrary on: library file version: '51.0.0') open ]
		raise: WasmWrongVersionError
		withExceptionDo: [ :error | self assert: error messageText includesAll: #( '52.0.1' '51.0.0' 'WasmDownloader new download' ) ]
]

{ #category : 'tests' }
WasmLibraryTest >> testFileThatIsNoLibrary [

	| file |
	file := directory / 'library'.
	file writeStreamDo: [ :stream | stream nextPutAll: 'version https://git-lfs.github.com/spec/v1' ].
	self
		should: [ (WasmLibrary on: file) open ]
		raise: WasmWrongArchitectureError
		whoseDescriptionIncludes: 'no native library'
		description: 'It says that the file is no library'
]

{ #category : 'tests' }
WasmLibraryTest >> testLibraryOfAnotherProcessor [

	| file |
	file := directory / 'library'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: (WasmBinaryFormatTest elfHeaderFor: 243) ].
	self should: [ (WasmLibrary on: file) open ] raise: WasmWrongArchitectureError withExceptionDo: [ :error |
			self assert: error messageText includesAll: {
					'Linux processor 243'.
					WasmBinaryFormat thisTarget.
					'WasmDownloader new download' } ]
]

{ #category : 'tests' }
WasmLibraryTest >> testLibraryThatTheSystemRefuses [
	"The header names this system and this processor, and nothing follows. A good library is loaded already, and must not take its place."

	| bytes |
	bytes := self needLibrary library file binaryReadStreamDo: [ :stream | stream next: 64 ].
	bytes replaceFrom: 33 to: 64 with: (ByteArray new: 32).
	self withFileOf: bytes , (ByteArray new: 5000) do: [ :copy |
			WasmLibrary path: copy.
			self should: [ WasmRuntime current ] raise: WasmLibraryError withExceptionDo: [ :error |
					self assert: error messageText includesAll: {
							copy fullName.
							'cannot be loaded as Wasmtime' } ] ]
]

{ #category : 'tests' }
WasmLibraryTest >> testLibraryWithoutTheFunctions [
	"A library that loads, but is not Wasmtime: one of the VM."

	| file |
	self needLibrary.
	file := Smalltalk vm fullPath asFileReference parent allFiles detect: [ :each | each basename includesSubstring: 'FilePlugin' ].
	self
		should: [ (WasmLibrary on: file) open ]
		raise: WasmLibraryError
		whoseDescriptionIncludes: 'lacks the function wasm_config_new'
		description: 'It names the function'
]

{ #category : 'tests' }
WasmLibraryTest >> testMissingPathOfTheEnvironmentVariable [

	WasmLibrary path: nil.
	OSEnvironment current at: WasmLibrary variableName put: '/no/such/library'.
	self
		should: [ WasmLibrary find ]
		raise: WasmLibraryNotFoundError
		withExceptionDo: [ :error |
		self assert: error messageText includesAll: #( '/no/such/library' 'WASMTIME_LIBRARY' 'WasmDownloader new download' ) ]
]

{ #category : 'tests' }
WasmLibraryTest >> testMissingPathSaysWhatToDo [

	WasmLibrary path: '/no/such/library'.
	self
		should: [ WasmLibrary find ]
		raise: WasmLibraryNotFoundError
		withExceptionDo: [ :error |
		self assert: error messageText includesAll: #( '/no/such/library' 'WasmLibrary path:' 'WasmDownloader new download' ) ]
]

{ #category : 'tests' }
WasmLibraryTest >> testPathMayBeADirectory [

	| file |
	file := directory / 'runtime' / 'lib' / (WasmLibrary fileNameFor: WasmBinaryFormat thisTarget).
	file ensureCreateFile.
	WasmLibrary path: directory / 'runtime'.
	self assert: WasmLibrary find file equals: file.
	WasmLibrary path: file parent.
	self assert: WasmLibrary find file equals: file
]

{ #category : 'tests' }
WasmLibraryTest >> testPathOfTheUserComesFirst [

	| file |
	OSEnvironment current at: WasmLibrary variableName put: '/not/this/one'.
	file := directory / 'my library'.
	file ensureCreateFile.
	WasmLibrary path: file.
	self assert: WasmLibrary find file equals: file
]

{ #category : 'tests' }
WasmLibraryTest >> testVersion [

	self assert: self needLibrary library version equals: WasmLibrary version
]

{ #category : 'private' }
WasmLibraryTest >> withFileOf: bytes do: aBlock [
	"The loader of the system needs a file on the disk."

	| file |
	file := FileLocator temp asFileReference / UUID new asString.
	^ [
		  file binaryWriteStreamDo: [ :stream | stream nextPutAll: bytes ].
		  aBlock value: file ] ensure: [ file ensureDelete ]
]
