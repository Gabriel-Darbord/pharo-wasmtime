"
I test that the VM lives when a module traps. Another VM does it, on the image file that this one was started from or last saved to. So I am skipped when that file does not hold the check yet. Example:

	WasmSurvivalTest run: #testEveryTrap
"
Class {
	#name : 'WasmSurvivalTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'private' }
WasmSurvivalTest >> codeFor: aSelector [
	"The image on the disk may be older than this one."

	^ 'Smalltalk globals at: #WasmSurvivalCheck ifPresent: [ :check | check new {1} ] ifAbsent: [ #tooOld ]' format: { aSelector }
]

{ #category : 'private' }
WasmSurvivalTest >> outputOf: aSelector [
	"Send the message to a new WasmSurvivalCheck in another VM. Answer what it printed."

	| output command |
	output := FileReference newTempFilePrefix: 'survival' suffix: '.txt'.
	command := String streamContents: [ :stream |
			           self
				           quote: Smalltalk vm fullPath on: stream;
				           quote: '--headless' on: stream;
				           quote: Smalltalk imagePath on: stream;
				           quote: '--no-default-preferences' on: stream;
				           quote: 'eval' on: stream;
				           quote: (self codeFor: aSelector) on: stream.
			           stream << '> '.
			           self quote: output fullName on: stream.
			           stream << '2>&1' ].
	^ [
		  LibC runCommand: command.
		  output contents ] ensure: [ output ensureDelete ]
]

{ #category : 'private' }
WasmSurvivalTest >> quote: aString on: aStream [
	"For the shell of macOS and Linux."

	aStream
		<< $';
		<< (aString copyReplaceAll: '''' with: '''\''''');
		<< ''' '
]

{ #category : 'running' }
WasmSurvivalTest >> setUp [

	super setUp.
	self needLibrary.
	self timeLimit: 2 minutes.
	OSPlatform current isWindows ifTrue: [ self skipFor: 'This test starts a VM with the shell of macOS and Linux' ].
	((self outputOf: #expectedCodes) includesSubstring: 'tooOld') ifTrue: [
		self skipFor: 'The image file does not hold the check. Save the image first' ]
]

{ #category : 'tests' }
WasmSurvivalTest >> testEveryTrap [

	| check |
	check := WasmSurvivalCheck new.
	self assert: (self outputOf: #run) trimBoth equals: check expectedCodes printString
]

{ #category : 'tests' }
WasmSurvivalTest >> testSignalsEndTheVM [
	"The reason for the setting. If this fails, Wasmtime or the VM changed, and docs/safety.md must change too."

	OSPlatform current isMacOS ifFalse: [ self skip: 'Only seen on macOS' ].
	self deny: ((self outputOf: #runWithSignals) includesSubstring: 'memoryOutOfBounds')
]
