"
I am the superclass of the tests that need something from outside the image: the Wasmtime library, a C compiler, a checkout of the repository.

When it is absent, the test is skipped with a reason. On a continuous integration server, which sets the environment variable CI, it fails instead: there a test that does not run must be seen. With the environment variable WASMTIME_DOWNLOAD, the first test that needs the library downloads it.

Example:

	WasmLibrary path: '/path/to/libwasmtime.so'.
	WasmFunctionTest suite run
"
Class {
	#name : 'WasmTestCase',
	#superclass : 'TestCase',
	#category : 'Wasmtime-Tests-Support',
	#package : 'Wasmtime-Tests',
	#tag : 'Support'
}

{ #category : 'testing' }
WasmTestCase class >> isAbstract [

	^ self == WasmTestCase
]

{ #category : 'support' }
WasmTestCase >> instanceFrom: aText [
	"An instance of a module in text form that needs no imports."

	self needLibrary.
	^ (WasmModule fromText: aText) instantiate
]

{ #category : 'testing' }
WasmTestCase >> isDownloadAllowed [

	^ OSEnvironment current includesKey: 'WASMTIME_DOWNLOAD'
]

{ #category : 'testing' }
WasmTestCase >> isOnContinuousIntegration [

	^ OSEnvironment current includesKey: 'CI'
]

{ #category : 'running' }
WasmTestCase >> needCommand [
	"Answer the path of the command wasmtime, or skip the test."

	^ OSEnvironment current
		  at: 'WASMTIME_COMMAND'
		  ifAbsent: [ self skipFor: 'The environment variable WASMTIME_COMMAND does not name the command wasmtime.' ]
]

{ #category : 'running' }
WasmTestCase >> needComponentOf: aPublishedComponentClass [
	"Answer an instance, whose component comes from the checkout and not from the network."

	| published |
	self needLibrary.
	published := aPublishedComponentClass new.
	published install: (self needRepositoryFile: 'components/' , published archiveName).
	^ published
]

{ #category : 'running' }
WasmTestCase >> needLibrary [
	"Answer the runtime, or skip the test when no library is found. The environment variable WASMTIME_DOWNLOAD asks to download it instead."

	^ [ WasmRuntime current ]
		  on: WasmLibraryNotFoundError
		  do: [ :error |
				  self isDownloadAllowed ifFalse: [ self skipFor: error messageText ].
				  self timeLimit: 10 minutes.
				  WasmDownloader new download.
				  error retry ]
]

{ #category : 'running' }
WasmTestCase >> needModuleOf: aPublishedModuleClass [
	"Answer an instance, or skip the test when its module was not downloaded."

	| published |
	self needLibrary.
	published := aPublishedModuleClass new.
	published file exists ifTrue: [ ^ published ].
	self isDownloadAllowed ifFalse: [ self skipFor: 'The module of ' , aPublishedModuleClass name , ' was not downloaded.' ].
	self timeLimit: 10 minutes.
	published download.
	^ published
]

{ #category : 'running' }
WasmTestCase >> needRepositoryFile: aPath [
	"Answer a file of my repository, or skip the test when no checkout is known: the one of the continuous integration server, or the one that Iceberg has."

	| directories |
	directories := OrderedCollection new.
	OSEnvironment current at: 'GITHUB_WORKSPACE' ifPresent: [ :path | directories add: path asFileReference ].
	IceRepository registry do: [ :each | each location ifNotNil: [ :location | directories add: location ] ].
	^ directories
		  detect: [ :each | (each / aPath) exists ]
		  ifFound: [ :directory | directory / aPath ]
		  ifNone: [ self skipFor: 'No checkout of the repository holds ' , aPath ]
]

{ #category : 'running' }
WasmTestCase >> skipFor: aReason [

	self isOnContinuousIntegration ifTrue: [ self fail: aReason ].
	self skip: aReason
]

{ #category : 'support' }
WasmTestCase >> wideText [
	"A text that takes more bytes than it has characters."

	^ 'd' , (Character value: 233) asString , 'j' , (Character value: 224) asString
]
