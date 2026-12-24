"
I am one run of a WASI program: what it wrote, and how it ended. My subclasses know how a module and a component speak to the system.

Example:

	| run |
	run := (WasmModule fromText: '(module
		(import ""wasi_snapshot_preview1"" ""proc_exit"" (func $exit (param i32)))
		(memory (export ""memory"") 0)
		(func (export ""_start"") (call $exit (i32.const 3))))') run: WasmProgram new.
	run status. ""3""
	run isSuccess ""false""

Instance variables:
- program: the WasmProgram, which says what the program gets
- store: the WasmStore where it runs
- output: the binary stream of the standard output
- errorOutput: the binary stream of the standard error output
- writtenSize: how many bytes the program wrote on both
- status: the number that the program ended with, or nil while it runs
"
Class {
	#name : 'WasmProgramRun',
	#superclass : 'Object',
	#instVars : [
		'program',
		'store',
		'output',
		'errorOutput',
		'writtenSize',
		'status'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'instance creation' }
WasmProgramRun class >> of: aProgram in: aStore [

	^ self new
		  program: aProgram store: aStore;
		  yourself
]

{ #category : 'releasing' }
WasmProgramRun >> close [
	"The store does not run any more."

	
]

{ #category : 'running' }
WasmProgramRun >> copyOutput [
	"Take what Wasmtime itself wrote for the program since the last time."

	
]

{ #category : 'accessing' }
WasmProgramRun >> errorOutput [
	"The bytes that the program wrote on its standard error output, unless the WasmProgram named a stream for them."

	^ errorOutput contents
]

{ #category : 'accessing' }
WasmProgramRun >> errorText [

	^ WasmText from: self errorOutput
]

{ #category : 'private' }
WasmProgramRun >> fill: aNativeConfiguration [
	"What a wasi_config_t needs beside what the WasmProgram says."

	
]

{ #category : 'initialization' }
WasmProgramRun >> initialize [

	super initialize.
	writtenSize := 0
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionErrors: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Errors'>
	^ self paneOf: self errorOutput on: aBuilder
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionErrorsContext: aContext [

	aContext active: (program errorOutput isNil and: [ errorOutput contents isNotEmpty ])
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionOutput: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Output'>
	^ self paneOf: self output on: aBuilder
]

{ #category : 'inspecting' }
WasmProgramRun >> inspectionOutputContext: aContext [
	"A stream that the WasmProgram named can be a file or a socket: I do not read it."

	aContext active: program output isNil
]

{ #category : 'testing' }
WasmProgramRun >> isSuccess [

	^ status = 0
]

{ #category : 'accessing' }
WasmProgramRun >> output [
	"The bytes that the program wrote on its standard output, unless the WasmProgram named a stream for them."

	^ output contents
]

{ #category : 'accessing' }
WasmProgramRun >> outputText [

	^ WasmText from: self output
]

{ #category : 'inspecting' }
WasmProgramRun >> paneOf: someBytes on: aBuilder [
	"The bytes as text, or as they are when they are no text."

	| text |
	text := [ WasmText from: someBytes ]
		        on: ZnCharacterEncodingError
		        do: [ :error | someBytes printString ].
	^ aBuilder newText
		  text: text;
		  beNotEditable;
		  yourself
]

{ #category : 'printing' }
WasmProgramRun >> printOn: aStream [

	super printOn: aStream.
	aStream << '(status: '.
	aStream print: status.
	aStream << ', '.
	aStream print: writtenSize.
	aStream << ' bytes written)'
]

{ #category : 'accessing' }
WasmProgramRun >> program [

	^ program
]

{ #category : 'initialization' }
WasmProgramRun >> program: aProgram store: aStore [

	program := aProgram.
	store := aStore.
	output := program output ifNil: [ WriteStream on: ByteArray new ].
	errorOutput := program errorOutput ifNil: [ WriteStream on: ByteArray new ].
	store checkHasNoProgram.
	store beginProgram: self with: (program newNativeFor: store library with: [ :native | self fill: native ])
]

{ #category : 'private' }
WasmProgramRun >> reserve: aSize [
	"Count what is written, before it is copied."

	writtenSize + aSize > program outputLimit ifTrue: [
		WasmLimitError signal: ('The program writes more than its limit of {1} bytes.' format: { program outputLimit }) ].
	writtenSize := writtenSize + aSize
]

{ #category : 'running' }
WasmProgramRun >> runDuring: aBlock [
	"A program ends when its function _start returns, or when it says so with a status."

	status := [
		          aBlock value.
		          0 ]
		          on: WasmExit
		          do: [ :exit | exit status ]
]

{ #category : 'accessing' }
WasmProgramRun >> status [
	"0 when all went well."

	^ status
]

{ #category : 'accessing' }
WasmProgramRun >> store [

	^ store
]
