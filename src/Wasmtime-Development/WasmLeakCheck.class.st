"
I make, call and drop many modules, half of them with an error, and I look at what is left: the objects of Wasmtime, and the memory of the process. Nothing is closed by hand: the garbage collector of Pharo must be enough.

Example, small:

	| check |
	check := WasmLeakCheck new.
	check run: 100.
	check report

Instance variables:
- library: a WasmCountingLibrary of my own
- engine: the engine of all modules
- samples: the memory of the process in bytes, ten times during the run
"
Class {
	#name : 'WasmLeakCheck',
	#superclass : 'Object',
	#instVars : [
		'library',
		'engine',
		'samples'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'accessing' }
WasmLeakCheck >> allowedGrowth [
	"How many bytes the process can grow in the second half of a run. The smallest object that a round makes in Wasmtime and forgets would be seen: a module takes some kilobytes, and an error or a trap some hundred bytes."

	^ 5 * 1024 * 1024
]

{ #category : 'private' }
WasmLeakCheck >> collectGarbage [
	"An object of Wasmtime is released in a process of its own, after its owner was collected."

	3 timesRepeat: [
			Smalltalk garbageCollect.
			20 milliSeconds wait ]
]

{ #category : 'accessing' }
WasmLeakCheck >> correctText [

	^ '(module (import "pharo" "add" (func $add (param i32) (result i32))) (memory 1) (func (export "run") (result i32) (i32.store (i32.const 8) (i32.const {1})) (call $add (i32.load (i32.const 8)))))'
]

{ #category : 'accessing' }
WasmLeakCheck >> errors [
	"How each module with an error goes wrong, and the error of Pharo that must come: while it is translated, checked, linked, started, called, by its limits, and in a block of Pharo."

	^ {
		  ('(module (func (export "run") (result i32) i32.const {1})' -> WasmModuleError).
		  ('(module (func (export "run") (result i64) i32.const {1}))' -> WasmModuleError).
		  ('(module (import "pharo" "none" (func)) (func (export "run") (result i32) i32.const {1}))' -> WasmLinkError).
		  ('(module (func $start (if (i32.const {1}) (then unreachable))) (start $start))' -> WasmTrap).
		  ('(module (func (export "run") (result i32) i32.const {1} i32.const 0 i32.div_u))' -> WasmTrap).
		  ('(module (memory 65536) (func (export "run") (result i32) i32.const {1}))' -> WasmLimitError).
		  ('(module (import "pharo" "wrong" (func (param i32))) (func (export "run") (call 0 (i32.const {1}))))' -> ZeroDivide).
		  ('(module (tag $wrong (param i32)) (func (export "run") (throw $wrong (i32.const {1}))))' -> WasmUncaughtException) }
]

{ #category : 'private' }
WasmLeakCheck >> fillImports: imports [

	imports
		at: 'pharo' at: 'add' do: [ :number | number + 1 ];
		at: 'pharo' at: 'wrong' do: [ :number | number / 0 ]
]

{ #category : 'accessing' }
WasmLeakCheck >> growth [
	"The first half only fills the free lists of the memory."

	^ samples last - (samples at: samples size // 2)
]

{ #category : 'initialization' }
WasmLeakCheck >> initialize [

	super initialize.
	library := WasmCountingLibrary on: WasmLibrary find file.
	engine := WasmEngine on: (WasmRuntime on: library) configuration: WasmConfiguration new.
	samples := OrderedCollection new
]

{ #category : 'accessing' }
WasmLeakCheck >> objectsLeft [
	"Only the engine must be there."

	| left |
	self collectGarbage.
	left := library left.
	(left removeKey: #engine ifAbsent: [ 0 ]) = 1 ifFalse: [ self error: 'The engine is gone' ].
	^ left
]

{ #category : 'accessing' }
WasmLeakCheck >> report [

	^ String streamContents: [ :stream |
			  stream
				  << 'Made: ';
				  << (self textOf: library made);
				  lf.
			  stream
				  << 'Released: ';
				  << (self textOf: library released);
				  lf.
			  stream
				  << 'Not released, without the engine: ';
				  << self objectsLeft asString;
				  lf.
			  stream << 'Memory of the process in MB: '.
			  samples do: [ :each | stream << (each / 1048576) rounded asString ] separatedBy: [ stream space ].
			  stream lf ]
]

{ #category : 'running' }
WasmLeakCheck >> run [
	"10,000 modules. Signal an error when something is left."

	self run: 5000.
	(self objectsLeft isEmpty and: [ self growth < self allowedGrowth ]) ifFalse: [ self error: self report ].
	^ self report
]

{ #category : 'running' }
WasmLeakCheck >> run: aCount [

	1 to: aCount do: [ :index |
			self runCorrect: index.
			self runWrong: index.
			index \\ 100 = 0 ifTrue: [ Smalltalk garbageCollect ].
			index * 10 \\ aCount < 10 ifTrue: [ self sample ] ]
]

{ #category : 'running' }
WasmLeakCheck >> runCorrect: aNumber [

	(self runText: self correctText number: aNumber) value = (aNumber + 1) ifFalse: [ self error: 'A module answered another number' ]
]

{ #category : 'private' }
WasmLeakCheck >> runText: aText number: aNumber [

	| instance |
	instance := (WasmModule fromText: (aText format: { aNumber }) engine: engine)
		            instantiateIn: (WasmStore on: engine)
		            with: [ :imports | self fillImports: imports ].
	^ instance at: 'run'
]

{ #category : 'running' }
WasmLeakCheck >> runWrong: aNumber [

	| case |
	case := self errors atWrap: aNumber.
	[ (self runText: case key number: aNumber) value ]
		on: case value
		do: [ :error | ^ self ].
	self error: 'There was no ' , case value name
]

{ #category : 'private' }
WasmLeakCheck >> sample [

	self collectGarbage.
	samples add: WasmProcessMemory new residentBytes
]

{ #category : 'accessing' }
WasmLeakCheck >> textOf: aBag [

	^ ', ' join: (aBag asSet sorted collect: [ :kind |
				   '{1} {2}' format: {
						   kind.
						   (aBag occurrencesOf: kind) } ])
]
