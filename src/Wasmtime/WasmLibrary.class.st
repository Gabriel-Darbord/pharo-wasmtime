"
I am the native library of Wasmtime: a file that I check before I use it, and the functions of C in it. I say what to do when the file is absent, was built for another system or processor, or is another version.

My class finds the file, in this order:
1. the path given to `WasmLibrary path:`
2. the path in the environment variable WASMTIME_LIBRARY
3. the directory where WasmDownloader puts it
4. the directories of the system where package managers put libraries

The first two are the user's choice: when nothing is there, it is an error, and the next ones are not tried.

Example:

	WasmLibrary path: '/opt/wasmtime/lib/libwasmtime.dylib'.
	WasmLibrary find open version ""'52.0.1'""

Instance variables:
- file: the file of the library
- expectedVersion: the only version of Wasmtime that I accept
- loaderHandle: what the loader of the system answered for the file, once it is open
- functions: the functions of C already called, by name
"
Class {
	#name : 'WasmLibrary',
	#superclass : 'Object',
	#instVars : [
		'file',
		'expectedVersion',
		'loaderHandle',
		'functions'
	],
	#pools : [
		'WasmLayout'
	],
	#classInstVars : [
		'path'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'finding' }
WasmLibrary class >> advice [

	^ 'Give its path with: WasmLibrary path: ''/path/to/{1}''. Or download version {2} with: WasmDownloader new download.' format: {
			  (self fileNameFor: WasmBinaryFormat thisTarget).
			  self version }
]

{ #category : 'finding' }
WasmLibrary class >> directories [
	"Where to look when the user gave no path."

	^ { WasmDownloader defaultDirectory } , (self systemDirectories collect: [ :each | each asFileReference ])
]

{ #category : 'private' }
WasmLibrary class >> fileIn: aDirectory [

	^ self fileIn: aDirectory target: WasmBinaryFormat thisTarget
]

{ #category : 'private' }
WasmLibrary class >> fileIn: aDirectory target: aTarget [
	"The library in a directory, or in its directory lib or bin, as in the archives of the releases. Nil when there is none."

	{
		aDirectory.
		(aDirectory / 'lib').
		(aDirectory / 'bin') } do: [ :directory |
			| file |
			file := directory / (self fileNameFor: aTarget).
			file exists ifTrue: [ ^ file ] ].
	^ nil
]

{ #category : 'private' }
WasmLibrary class >> fileNameFor: aTarget [

	(aTarget beginsWith: 'Windows') ifTrue: [ ^ 'wasmtime.dll' ].
	^ (aTarget beginsWith: 'macOS')
		  ifTrue: [ 'libwasmtime.dylib' ]
		  ifFalse: [ 'libwasmtime.so' ]
]

{ #category : 'finding' }
WasmLibrary class >> find [
	"The library to use, or an error that says where I looked."

	path ifNotNil: [ :given | ^ self libraryAt: given chosenBy: 'WasmLibrary path:' ].
	OSEnvironment current
		at: self variableName
		ifPresent: [ :given | ^ self libraryAt: given asFileReference chosenBy: 'the environment variable ' , self variableName ].
	self directories do: [ :directory | (self fileIn: directory) ifNotNil: [ :file | ^ self on: file ] ].
	^ WasmLibraryNotFoundError signal: ('There is no Wasmtime library in: {1}. {2}' format: {
				   (', ' join: (self directories collect: [ :each | each fullName ])).
				   self advice })
]

{ #category : 'private' }
WasmLibrary class >> libraryAt: aFile chosenBy: aString [

	| file |
	file := aFile isDirectory
		        ifTrue: [ self fileIn: aFile ]
		        ifFalse: [ aFile ].
	(file isNotNil and: [ file exists ]) ifFalse: [
			WasmLibraryNotFoundError signal: ('There is no Wasmtime library at {1}, the path given by {2}. {3}' format: {
						 aFile fullName.
						 aString.
						 self advice }) ].
	^ self on: file
]

{ #category : 'instance creation' }
WasmLibrary class >> on: aFile [

	^ self on: aFile version: self version
]

{ #category : 'instance creation' }
WasmLibrary class >> on: aFile version: aString [
	"I accept only this version."

	^ self new
		  file: aFile asFileReference version: aString;
		  yourself
]

{ #category : 'finding' }
WasmLibrary class >> path [

	^ path
]

{ #category : 'accessing' }
WasmLibrary class >> path: aFileOrNil [
	"Use this library from now on: a file, or a directory that holds it. With nil, look for it again.
	What was made with another library goes on with that one."

	path := aFileOrNil ifNotNil: [ :given | given asFileReference ].
	WasmRuntime reset
]

{ #category : 'finding' }
WasmLibrary class >> systemDirectories [

	OSPlatform current isMacOS ifTrue: [ ^ #( '/opt/homebrew/lib' '/usr/local/lib' ) ].
	OSPlatform current isWindows ifTrue: [ ^ #(  ) ].
	^ #( '/usr/local/lib' '/usr/lib' '/usr/lib64' '/usr/lib/x86_64-linux-gnu' '/usr/lib/aarch64-linux-gnu' )
]

{ #category : 'accessing' }
WasmLibrary class >> variableName [

	^ 'WASMTIME_LIBRARY'
]

{ #category : 'accessing' }
WasmLibrary class >> version [
	"The only version of Wasmtime that this binding is written for."

	^ '52.0.1'
]

{ #category : 'private' }
WasmLibrary >> addressFromUnixLoaderOf: aName [

	| find |
	find := self loaderFunction: 'dlsym' with: {
			        TFBasicType pointer.
			        TFBasicType pointer }.
	^ self withCString: aName do: [ :name |
			  self run: find with: {
					  loaderHandle.
					  name } ]
]

{ #category : 'private' }
WasmLibrary >> addressOf: aName [

	| address |
	address := loaderHandle
		           ifNil: [
				           [ ExternalAddress loadSymbol: aName module: file fullName ]
					           on: Error
					           do: [ ExternalAddress null ] ]
		           ifNotNil: [ self addressFromUnixLoaderOf: aName ].
	address isNull ifTrue: [ self refuseFor: 'it lacks the function ' , aName ].
	^ address
]

{ #category : 'memory' }
WasmLibrary >> addressesOfVector: anAddress [
	"The addresses that a vector such as wasm_valtype_vec_t holds."

	| data |
	data := anAddress pointerAtOffset: VectorData.
	^ (1 to: (anAddress uint64AtOffset: 0)) collect: [ :index | data pointerAtOffset: (index - 1) * 8 ]
]

{ #category : 'memory' }
WasmLibrary >> allocate: aSize during: aBlock [
	"Give the block some memory of C, filled with zeros, which is freed afterwards."

	| address |
	address := ExternalAddress allocate: aSize.
	^ [
		  0 to: aSize - 1 do: [ :offset | address uint8AtOffset: offset put: 0 ].
		  aBlock value: address ] ensure: [ address free ]
]

{ #category : 'memory' }
WasmLibrary >> bytesOfVector: anAddress [
	"The bytes of a wasm_byte_vec_t: how many there are, and where they are."

	| size |
	size := anAddress uint64AtOffset: 0.
	size = 0 ifTrue: [ ^ #[  ] ].
	^ (anAddress pointerAtOffset: VectorData) copyFrom: 1 to: size
]

{ #category : 'calling' }
WasmLibrary >> call: aName with: arguments [
	"Call a function of C, and answer what it returns, as it is. An address is an ExternalAddress, and a bool is 0 or 1."

	^ TFSameThreadRunner uniqueInstance
		  invokeFunction: (functions at: aName ifAbsentPut: [ self functionNamed: aName ])
		  withArguments: arguments
]

{ #category : 'calling' }
WasmLibrary >> check: aName with: arguments [
	"Call a function of C that returns an address of wasmtime_error_t, and signal the error."

	self check: aName with: arguments orSignal: WasmError
]

{ #category : 'calling' }
WasmLibrary >> check: aName with: arguments orSignal: anErrorClass [

	(self failureOf: aName with: arguments) ifNotNil: [ :failure | failure signalAs: anErrorClass ]
]

{ #category : 'private' }
WasmLibrary >> checkTarget [
	"Loading a library of another system or processor fails without a reason: say it before."

	| targets |
	targets := (WasmBinaryFormat readFile: file) targets.
	(targets includes: WasmBinaryFormat thisTarget) ifTrue: [ ^ self ].
	WasmWrongArchitectureError signal: ('{1} is {2}, and this VM needs a library for {3}. {4}' format: {
				 file fullName.
				 (targets ifEmpty: [ 'no native library' ] ifNotEmpty: [ 'a library for ' , (targets joinUsing: ' and ') ]).
				 WasmBinaryFormat thisTarget.
				 self class advice })
]

{ #category : 'private' }
WasmLibrary >> checkVersion [

	| found |
	found := self version.
	found = expectedVersion ifTrue: [ ^ self ].
	WasmWrongVersionError signal: ('{1} is Wasmtime {2}, and this binding is written for Wasmtime {3} only. {4}' format: {
				 file fullName.
				 found.
				 expectedVersion.
				 self class advice })
]

{ #category : 'private' }
WasmLibrary >> compileEmptyModuleOn: anEngine [

	^ self withBytes: #[ 0 97 115 109 1 0 0 0 ] do: [ :bytes |
			  self allocate: 8 during: [ :result |
					  self check: #wasmtime_module_new with: {
							  anEngine.
							  bytes.
							  8.
							  result }.
					  [
						  self takeBytesFrom: [ :vector |
								  self check: #wasmtime_module_serialize with: {
										  (result pointerAtOffset: 0).
										  vector } ] ] ensure: [ self call: #wasmtime_module_delete with: { (result pointerAtOffset: 0) } ] ] ]
]

{ #category : 'calling' }
WasmLibrary >> failureOf: aName with: arguments [
	"Call a function of C that returns an address of wasmtime_error_t. Answer nil when all went well, and the WasmFailure otherwise."

	| error |
	error := self call: aName with: arguments.
	^ error isNull ifFalse: [ WasmFailure takeError: error from: self ]
]

{ #category : 'accessing' }
WasmLibrary >> file [

	^ file
]

{ #category : 'initialization' }
WasmLibrary >> file: aFileReference version: aString [

	file := aFileReference.
	expectedVersion := aString.
	functions := IdentityDictionary new
]

{ #category : 'private' }
WasmLibrary >> functionNamed: aName [

	^ TFExternalFunction fromAddress: (self addressOf: aName) definition: (WasmFunctionDeclarations definitionOf: aName)
]

{ #category : 'private' }
WasmLibrary >> loaderFunction: aName with: parameterTypes [

	^ TFExternalFunction
		  fromAddress: (ExternalAddress loadSymbol: aName)
		  definition: (TFFunctionDefinition parameterTypes: parameterTypes returnType: TFBasicType pointer)
]

{ #category : 'loading' }
WasmLibrary >> open [
	"Check the file, load it, and refuse another version. An address found in one run of the VM is worth nothing in the next one: open me once in each."

	self checkTarget.
	functions := IdentityDictionary new.
	loaderHandle := OSPlatform current isWindows ifFalse: [ self openWithUnixLoader ].
	self checkVersion
]

{ #category : 'private' }
WasmLibrary >> openWithUnixLoader [
	"I call the loader of the system myself. When a library cannot be loaded, the VM looks for the function in those loaded before, and would answer the one of another Wasmtime.
	dlerror is found first, because finding a function makes the loader forget its last error."

	| open reason handle |
	open := self loaderFunction: 'dlopen' with: {
			        TFBasicType pointer.
			        TFBasicType sint }.
	reason := self loaderFunction: 'dlerror' with: #(  ).
	handle := self withCString: file fullName do: [ :name |
			          self run: open with: {
					          name.
					          self unixLoaderFlags } ].
	handle isNull ifTrue: [ self refuseFor: (self run: reason with: #(  )) utf8StringFromCString ].
	^ handle
]

{ #category : 'private' }
WasmLibrary >> refuseFor: aReason [

	WasmLibraryError signal: ('{1} cannot be loaded as Wasmtime: {2}. {3}' format: {
				 file fullName.
				 aReason.
				 self class advice })
]

{ #category : 'private' }
WasmLibrary >> run: aFunction with: arguments [

	^ TFSameThreadRunner uniqueInstance invokeFunction: aFunction withArguments: arguments
]

{ #category : 'loading' }
WasmLibrary >> safeConfiguration [
	"A new wasm_config_t in which Wasmtime leaves the signals of the processor to the VM. Every engine is made from one of these."

	| configuration |
	configuration := self call: #wasm_config_new with: #(  ).
	self call: #wasmtime_config_signals_based_traps_set with: {
			configuration.
			0 }.
	^ configuration
]

{ #category : 'memory' }
WasmLibrary >> stringOfVector: anAddress [
	"The string of a wasm_byte_vec_t. A name in a module is always in UTF-8."

	^ WasmText from: (self bytesOfVector: anAddress)
]

{ #category : 'memory' }
WasmLibrary >> takeBytesFrom: aBlock [
	"The block has a wasm_byte_vec_t filled at the address that it gets. Answer its bytes, and free them."

	^ self allocate: VectorSize during: [ :vector |
			  aBlock value: vector.
			  [ self bytesOfVector: vector ] ensure: [ self call: #wasm_byte_vec_delete with: { vector } ] ]
]

{ #category : 'calling' }
WasmLibrary >> test: aName with: arguments [
	"Call a function of C that returns a bool."

	^ (self call: aName with: arguments) ~= 0
]

{ #category : 'private' }
WasmLibrary >> unixLoaderFlags [
	"RTLD_NOW, so that all is found now or the loading fails, and RTLD_LOCAL, so that nothing else sees the functions of this library."

	^ OSPlatform current isMacOS
		  ifTrue: [ 2 bitOr: 4 ]
		  ifFalse: [ 2 ]
]

{ #category : 'accessing' }
WasmLibrary >> version [
	"The version of the library, such as '52.0.1'. No function of C answers it, but Wasmtime writes it into each module that it compiles: I compile an empty one. The functions that I use for this are the same since many versions, and take no structure."

	| engine |
	engine := self call: #wasm_engine_new_with_config with: { self safeConfiguration }.
	^ [ self versionInCompiledModule: (self compileEmptyModuleOn: engine) ] ensure: [
		  self call: #wasm_engine_delete with: { engine } ]
]

{ #category : 'private' }
WasmLibrary >> versionInCompiledModule: aByteArray [
	"The version is written as text, after a byte that holds the size of this text."

	aByteArray withIndexDo: [ :size :index |
			(size between: 5 and: 20) ifTrue: [
					| text |
					text := (aByteArray copyFrom: index + 1 to: (index + size min: aByteArray size)) asString.
					(text first isDigit and: [ text matchesRegex: '\d+\.\d+\.\d+(-\w+)?' ]) ifTrue: [ ^ text ] ] ].
	^ 'of an unknown version'
]

{ #category : 'memory' }
WasmLibrary >> withBytes: aByteArray do: aBlock [
	"Give the block the address of a copy of the bytes, followed by a zero."

	| address |
	address := ExternalAddress allocate: aByteArray size + 1.
	^ [
		  LibC memCopy: aByteArray to: address size: aByteArray size.
		  address uint8AtOffset: aByteArray size put: 0.
		  aBlock value: address ] ensure: [ address free ]
]

{ #category : 'memory' }
WasmLibrary >> withCString: aString do: aBlock [

	^ self withBytes: aString utf8Encoded asByteArray do: aBlock
]

{ #category : 'memory' }
WasmLibrary >> withCStrings: aCollection do: aBlock [
	"Give the block the address of a table with the address of each text, in UTF-8 and followed by a zero."

	| texts |
	texts := OrderedCollection new.
	^ [
		  self allocate: (aCollection size max: 1) * 8 during: [ :table |
				  aCollection withIndexDo: [ :each :index |
						  | bytes text |
						  bytes := each utf8Encoded asByteArray.
						  text := texts addLast: (ExternalAddress allocate: bytes size + 1).
						  LibC memCopy: bytes to: text size: bytes size.
						  text uint8AtOffset: bytes size put: 0.
						  table pointerAtOffset: (index - 1) * 8 put: text ].
				  aBlock value: table ] ] ensure: [ texts do: [ :each | each free ] ]
]
