"
I test that this binding and the C headers of Wasmtime say the same, see WasmHeaderCheck. I need a compiler for C++, and a library that came with its headers, as in the archives of Wasmtime.

	WasmHeaderTest suite run
"
Class {
	#name : 'WasmHeaderTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Development',
	#package : 'Wasmtime-Tests',
	#tag : 'Development'
}

{ #category : 'running' }
WasmHeaderTest >> needCheck [

	| headers |
	headers := self needLibrary library file parent parent / 'include'.
	(headers / 'wasmtime.h') exists ifFalse: [ self skipFor: 'There are no headers in ' , headers fullName ].
	(OSPlatform current isWindows or: [ (LibC runCommand: 'c++ --version > /dev/null 2>&1') isZero not ]) ifTrue: [
		self skipFor: 'There is no compiler for C++' ].
	^ WasmHeaderCheck on: headers
]

{ #category : 'tests' }
WasmHeaderTest >> testHeaders [

	| check |
	check := self needCheck.
	self timeLimit: 1 minute.
	self assertEmpty: check differences.
	self assert: check output lines size equals: check layouts size + check numbers size + check signatures size
]

{ #category : 'tests' }
WasmHeaderTest >> testLibraryHasEveryFunction [

	| library |
	library := self needLibrary library.
	WasmFunctionDeclarations all keysDo: [ :each | self deny: (library addressOf: each) isNull ]
]

{ #category : 'tests' }
WasmHeaderTest >> testTypes [

	| check |
	check := WasmHeaderCheck new.
	self assert: (check types: #( void pointer uint64 ) match: #( 'void' 'pointer' 'uint64' )).
	self assert: (check types: #( pointer uint64 ) match: #( 'pointer' 'anything' )).
	self assert: (check types: #( void pointer ) match: #( 'void' 'error' )).
	self deny: (check types: #( pointer ) match: #( 'error' )).
	self deny: (check types: #( void uint32 ) match: #( 'void' 'uint64' )).
	self deny: (check types: #( void uint64 ) match: #( 'void' 'int64' )).
	self deny: (check types: #( void uint64 ) match: #( 'void' 'pointer' )).
	self deny: (check types: #( void ) match: #( 'void' 'pointer' ))
]

{ #category : 'tests' }
WasmHeaderTest >> testWrongLayoutIsFound [

	| check size |
	check := self needCheck.
	self timeLimit: 1 minute.
	size := WasmLayout classPool at: #InstanceSize.
	[
		WasmLayout classPool at: #InstanceSize put: size + 8.
		self assertCollection: check differences hasSameElements: #( 'sizeof(wasmtime_instance_t): 24 in Pharo, 16 in C' ) ] ensure: [
		WasmLayout classPool at: #InstanceSize put: size ]
]
