"
I say what a WASI program gets when it runs. WASI is the interface to the system for programs in WebAssembly. A module has it in the version named wasi_snapshot_preview1, a component in the version 0.2. I am for both.

By default a program gets nothing: no arguments, no environment, an empty input and no folder. What it writes is kept in the image, up to a limit. It can always read the clocks and get random numbers. There is no network.

Example:

	| program run |
	program := WasmProgram new
		arguments: #( '--verbose' );
		at: 'LANG' put: 'en';
		inputText: 'some text';
		yourself.
	run := (WasmModule fromText: '(module
		(import ""wasi_snapshot_preview1"" ""fd_write"" (func $write (param i32 i32 i32 i32) (result i32)))
		(memory (export ""memory"") 1)
		(data (i32.const 0) ""\08\00\00\00\05\00\00\00hello"")
		(func (export ""_start"")
			(drop (call $write (i32.const 1) (i32.const 0) (i32.const 1) (i32.const 100)))))') run: program.
	run outputText. ""'hello'""
	run status ""0""

Instance variables:
- name: the first argument that the program sees, which is its own name
- arguments: the other ones
- environment: the variables of the environment, by name
- input: the bytes of the standard input
- folders: a WasmFolder for each folder that the program can use
- output: a binary stream for the standard output, or nil to keep it in the WasmProgramRun
- errorOutput: the same for the standard error output
- outputLimit: how many bytes the program can write on the two
"
Class {
	#name : 'WasmProgram',
	#superclass : 'Object',
	#instVars : [
		'name',
		'arguments',
		'environment',
		'input',
		'folders',
		'output',
		'errorOutput',
		'outputLimit'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'accessing' }
WasmProgram >> arguments [

	^ arguments
]

{ #category : 'accessing' }
WasmProgram >> arguments: aCollection [
	"What comes after the name of the program: some strings."

	aCollection do: [ :each | self checkText: each ].
	arguments := aCollection
]

{ #category : 'environment' }
WasmProgram >> at: aName put: aString [
	"Give the program this variable of the environment. It sees none of those of Pharo."

	self checkText: aName.
	self checkText: aString.
	(aName isEmpty or: [ aName includes: $= ]) ifTrue: [
		WasmArgumentError signal: ('{1} cannot be the name of a variable of the environment.' format: { aName printString }) ].
	^ environment at: aName put: aString
]

{ #category : 'private' }
WasmProgram >> checkText: aString [
	"C ends a text at its first zero."

	(aString includes: Character null) ifTrue: [
		WasmArgumentError signal: ('{1} contains a character 0, which C cannot pass on.' format: { aString printString }) ]
]

{ #category : 'accessing' }
WasmProgram >> environment [

	^ environment
]

{ #category : 'accessing' }
WasmProgram >> errorOutput [

	^ errorOutput
]

{ #category : 'accessing' }
WasmProgram >> errorOutput: aBinaryStream [
	"Write there what the program writes on its standard error output, as it comes."

	errorOutput := aBinaryStream
]

{ #category : 'private' }
WasmProgram >> fill: aNativeConfiguration library: aLibrary [

	aLibrary withCStrings: { name } , arguments do: [ :texts |
			aLibrary call: #wasi_config_set_argv with: {
					aNativeConfiguration.
					(arguments size + 1).
					texts } ].
	aLibrary withCStrings: environment keys do: [ :names |
			aLibrary withCStrings: environment values do: [ :values |
					aLibrary call: #wasi_config_set_env with: {
							aNativeConfiguration.
							environment size.
							names.
							values } ] ].
	aLibrary withBytes: input do: [ :bytes |
			aLibrary allocate: VectorSize during: [ :vector |
					aLibrary call: #wasm_byte_vec_new with: {
							vector.
							input size.
							bytes }.
					aLibrary call: #wasi_config_set_stdin_bytes with: {
							aNativeConfiguration.
							vector } ] ].
	folders do: [ :each | each openIn: aNativeConfiguration library: aLibrary ]
]

{ #category : 'folders' }
WasmProgram >> folders [

	^ folders
]

{ #category : 'initialization' }
WasmProgram >> initialize [
	"Nothing is given. The program can write 16 MiB."

	super initialize.
	name := 'program'.
	arguments := #(  ).
	environment := OrderedDictionary new.
	input := #[  ].
	folders := OrderedCollection new.
	outputLimit := 16 * 1024 * 1024
]

{ #category : 'accessing' }
WasmProgram >> input [

	^ input
]

{ #category : 'accessing' }
WasmProgram >> input: aByteArray [
	"All that the program can read on its standard input. Then the input is at its end."

	input := aByteArray
]

{ #category : 'accessing' }
WasmProgram >> inputText: aString [

	self input: aString utf8Encoded asByteArray
]

{ #category : 'accessing' }
WasmProgram >> name [

	^ name
]

{ #category : 'accessing' }
WasmProgram >> name: aString [
	"The name that the program sees as its own, for its messages."

	self checkText: aString.
	name := aString
]

{ #category : 'private' }
WasmProgram >> newNativeFor: aLibrary with: aBlock [
	"A wasi_config_t. The block can add something. The store takes it, and frees it."

	| configuration |
	configuration := aLibrary call: #wasi_config_new with: #(  ).
	[
		self fill: configuration library: aLibrary.
		aBlock value: configuration ] ifCurtailed: [ aLibrary call: #wasi_config_delete with: { configuration } ].
	^ configuration
]

{ #category : 'accessing' }
WasmProgram >> output [

	^ output
]

{ #category : 'accessing' }
WasmProgram >> output: aBinaryStream [
	"Write there what the program writes on its standard output, as it comes."

	output := aBinaryStream
]

{ #category : 'accessing' }
WasmProgram >> outputLimit [

	^ outputLimit
]

{ #category : 'accessing' }
WasmProgram >> outputLimit: aNumber [
	"How many bytes the program can write on its two outputs together. For one more, it ends with a WasmLimitError."

	outputLimit := aNumber
]

{ #category : 'folders' }
WasmProgram >> readFolder: aFileReference as: aPath [
	"Let the program read what is in the folder, under this path. It can change nothing there."

	self checkText: aPath.
	folders add: (WasmFolder folder: aFileReference path: aPath isWritable: false)
]

{ #category : 'folders' }
WasmProgram >> writeFolder: aFileReference as: aPath [
	"Let the program read, change, create and delete what is in the folder. Nothing limits how much it writes there."

	self checkText: aPath.
	folders add: (WasmFolder folder: aFileReference path: aPath isWritable: true)
]
