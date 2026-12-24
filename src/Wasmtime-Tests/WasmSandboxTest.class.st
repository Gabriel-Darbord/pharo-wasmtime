"
I test the four things that a module of a stranger must not be able to do. Each one fails with an error of its own. docs/sandbox.md tells what the sandbox promises.

	WasmSandboxTest suite run
"
Class {
	#name : 'WasmSandboxTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'tests' }
WasmSandboxTest >> testEndlessLoop [

	| instance |
	instance := self instanceFrom: '(module (func (export "loop") (loop $again (br $again))))'.
	instance store timeLimit: 100 milliSeconds.
	self should: [ (instance at: 'loop') value ] raise: WasmTimeLimitError.
	instance store fuel: 1000000.
	self should: [ (instance at: 'loop') value ] raise: WasmOutOfFuelError
]

{ #category : 'tests' }
WasmSandboxTest >> testFolderThatWasNotGiven [
	"The program asks for the file ../file in the folder that it got, and for a file of this computer in a folder that it did not get. 63 is the number of WASI for what is not allowed, and 8 for a folder that is not open."

	| folder module program |
	self needLibrary.
	module := WasmModule fromText: '(module
	(import "wasi_snapshot_preview1" "path_open" (func $open (param i32 i32 i32 i32 i32 i64 i64 i32 i32) (result i32)))
	(import "wasi_snapshot_preview1" "proc_exit" (func $end (param i32)))
	(memory (export "memory") 1)
	(data (i32.const 0) "../file")
	(func (export "_start")
		(call $end (call $open (i32.const 3) (i32.const 0) (i32.const 0) (i32.const 7) (i32.const 0) (i64.const 2) (i64.const 0) (i32.const 0) (i32.const 100)))))'.
	self assert: (module run: WasmProgram new) status equals: 8.
	folder := (FileLocator temp / ('wasm-sandbox-' , UUID new asString)) asFileReference.
	(folder / 'given') ensureCreateDirectory.
	folder / 'file' writeStreamDo: [ :stream | stream << 'secret' ].
	program := WasmProgram new.
	program readFolder: folder / 'given' as: '/'.
	[ self assert: (module run: program) status equals: 63 ] ensure: [ folder deleteAll ]
]

{ #category : 'tests' }
WasmSandboxTest >> testReadOutsideTheMemory [

	| instance |
	instance := self instanceFrom:
		            '(module (memory (export "memory") 1) (func (export "read") (param i32) (result i32) local.get 0 i32.load8_u))'.
	self assert: ((instance at: 'read') value: 65535) equals: 0.
	{
		65536.
		-1.
		(2 ** 31) } do: [ :address |
			[
				(instance at: 'read') value: address.
				self fail ]
				on: WasmTrap
				do: [ :trap | self assert: trap code equals: #memoryOutOfBounds ] ].
	self should: [ (instance at: 'memory') uint8AtOffset: 65536 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
WasmSandboxTest >> testTenGigabytes [
	"163,840 pages of 64 KiB."

	| instance |
	self needLibrary.
	self should: [ (WasmModule fromText: '(module (memory i64 163840))') instantiate ] raise: WasmLimitError.
	instance := self instanceFrom: '(module (memory i64 1) (func (export "grow") (result i64) (memory.grow (i64.const 163839))))'.
	self assert: (instance at: 'grow') value equals: -1
]
