"
I measure what a call costs each way, how long a module takes to start, and one heavy computation beside the same in Pharo. My report is a table in Markdown, with the median of several rounds. The page docs/speed.md holds one.

Example:

	WasmBenchmark new run

The computations are the Fibonacci numbers by recursion, which is nothing but calls, and the sieve of Eratosthenes, which is loops over a memory. The same algorithms are written in WebAssembly and in Pharo.

Instance variables:
- results: associations of what was measured and how many microseconds it took
- module, instance: the module that the calls go to
- unmeteredInstance: an instance of the same module that does not count what it executes, so that nothing can stop it
"
Class {
	#name : 'WasmBenchmark',
	#superclass : 'Object',
	#instVars : [
		'results',
		'module',
		'instance',
		'unmeteredInstance'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'computations' }
WasmBenchmark >> fibonacci: aNumber [

	^ aNumber < 2
		  ifTrue: [ aNumber ]
		  ifFalse: [ (self fibonacci: aNumber - 1) + (self fibonacci: aNumber - 2) ]
]

{ #category : 'initialization' }
WasmBenchmark >> initialize [

	super initialize.
	results := OrderedCollection new
]

{ #category : 'private' }
WasmBenchmark >> instanceOf: aModule [

	^ aModule instantiateWith: [ :imports | imports at: 'pharo' at: 'next' do: [ :number | number + 1 ] ]
]

{ #category : 'private' }
WasmBenchmark >> measure: aString function: aName argument: aNumber beside: aBlock [

	self measure: aString , ', in the module' times: 1 do: [ (instance at: aName) value: aNumber ].
	self measure: aString , ', in the module with `isMetered: false`' times: 1 do: [ (unmeteredInstance at: aName) value: aNumber ].
	self measure: aString , ', in Pharo' times: 1 do: [ aBlock value: aNumber ]
]

{ #category : 'private' }
WasmBenchmark >> measure: aString times: aNumber do: aBlock [
	"Note the median of several rounds, divided by the number of times that the block does the work."

	| rounds |
	aBlock value.
	Smalltalk garbageCollect.
	rounds := (1 to: self rounds) collect: [ :each | self microsecondsToRun: aBlock ].
	results add: aString -> ((rounds sorted at: self rounds + 1 // 2) / aNumber)
]

{ #category : 'measuring' }
WasmBenchmark >> measureCalls [

	| nothing add callPharo |
	nothing := instance at: 'nothing'.
	add := instance at: 'add'.
	callPharo := instance at: 'callPharo'.
	self measure: 'Pharo calls a function without arguments' times: 10000 do: [ 10000 timesRepeat: [ nothing value ] ].
	self
		measure: 'Pharo calls a function with two numbers and a result'
		times: 10000
		do: [ 10000 timesRepeat: [ add value: 40 value: 2 ] ].
	self measure: 'The module calls a block of Pharo with a number and a result' times: 10000 do: [ callPharo value: 10000 ]
]

{ #category : 'measuring' }
WasmBenchmark >> measureComputations [

	self
		measure: 'The 32nd Fibonacci number by recursion'
		function: 'fibonacci'
		argument: 32
		beside: [ :number | self fibonacci: number ].
	self
		measure: 'The primes below 10 million with a sieve'
		function: 'primesBelow'
		argument: 10000000
		beside: [ :number | self primesBelow: number ]
]

{ #category : 'measuring' }
WasmBenchmark >> measurePublishedModule: aPublishedModule [

	| bytes compiled |
	bytes := aPublishedModule file binaryReadStreamDo: [ :stream | stream upToEnd ].
	compiled := aPublishedModule module compiledBytes.
	self
		measure: ('Compile {1}, {2} MB' format: {
					 aPublishedModule name.
					 (self twoDigits: bytes size / 1000000) })
		times: 1
		do: [ (WasmModule fromBytes: bytes) close ].
	self
		measure: ('Load {1} from its compiled code' format: { aPublishedModule name })
		times: 1
		do: [ (WasmModule fromCompiledBytes: compiled engine: aPublishedModule module engine) close ]
]

{ #category : 'measuring' }
WasmBenchmark >> measurePublishedModules [
	"Those that were downloaded."

	WasmPublishedModule subclasses
		collect: [ :each | each new ]
		thenDo: [ :each | each file exists ifTrue: [ self measurePublishedModule: each ] ]
]

{ #category : 'measuring' }
WasmBenchmark >> measureStart [

	| bytes compiled |
	bytes := WasmModule bytesFromText: self moduleText.
	compiled := module compiledBytes.
	self
		measure: 'Compile a module of five small functions'
		times: 20
		do: [ 20 timesRepeat: [ (WasmModule fromBytes: bytes) close ] ].
	self
		measure: 'Load the same module from its compiled code'
		times: 20
		do: [ 20 timesRepeat: [ (WasmModule fromCompiledBytes: compiled engine: module engine) close ] ].
	self
		measure: 'Make an instance of it, with a store of its own'
		times: 100
		do: [ 100 timesRepeat: [ (self instanceOf: module) store close ] ]
]

{ #category : 'private' }
WasmBenchmark >> microsecondsToRun: aBlock [

	| start |
	start := Time microsecondClockValue.
	aBlock value.
	^ Time microsecondClockValue - start
]

{ #category : 'accessing' }
WasmBenchmark >> moduleText [

	^ '(module
	(import "pharo" "next" (func $next (param i32) (result i32)))
	(memory 160)
	(func (export "nothing"))
	(func (export "add") (param i32 i32) (result i32) (i32.add (local.get 0) (local.get 1)))
	(func (export "callPharo") (param $count i32) (result i32)
		(local $number i32)
		(loop $again
			(local.set $number (call $next (local.get $number)))
			(br_if $again (i32.lt_u (local.get $number) (local.get $count))))
		(local.get $number))
	(func $fibonacci (export "fibonacci") (param $n i32) (result i32)
		(if (result i32) (i32.lt_u (local.get $n) (i32.const 2))
			(then (local.get $n))
			(else (i32.add
				(call $fibonacci (i32.sub (local.get $n) (i32.const 1)))
				(call $fibonacci (i32.sub (local.get $n) (i32.const 2)))))))
	(func (export "primesBelow") (param $limit i32) (result i32)
		(local $number i32) (local $multiple i32) (local $count i32)
		(memory.fill (i32.const 0) (i32.const 1) (local.get $limit))
		(local.set $number (i32.const 2))
		(block $done (loop $next
			(br_if $done (i32.ge_u (local.get $number) (local.get $limit)))
			(if (i32.load8_u (local.get $number)) (then
				(local.set $count (i32.add (local.get $count) (i32.const 1)))
				(if (i32.lt_u (local.get $number) (i32.const 46341)) (then
					(local.set $multiple (i32.mul (local.get $number) (local.get $number)))
					(block $marked (loop $mark
						(br_if $marked (i32.ge_u (local.get $multiple) (local.get $limit)))
						(i32.store8 (local.get $multiple) (i32.const 0))
						(local.set $multiple (i32.add (local.get $multiple) (local.get $number)))
						(br $mark)))))))
			(local.set $number (i32.add (local.get $number) (i32.const 1)))
			(br $next)))
		(local.get $count)))'
]

{ #category : 'computations' }
WasmBenchmark >> primesBelow: aLimit [
	"The same loops as in the module."

	| flags count number |
	flags := ByteArray new: aLimit withAll: 1.
	count := 0.
	number := 2.
	[ number < aLimit ] whileTrue: [
			(flags at: number + 1) = 1 ifTrue: [
					count := count + 1.
					number * number to: aLimit - 1 by: number do: [ :multiple | flags at: multiple + 1 put: 0 ] ].
			number := number + 1 ].
	^ count
]

{ #category : 'reporting' }
WasmBenchmark >> report [
	"A table in Markdown."

	^ String streamContents: [ :stream |
			  stream
				  << '| What | Time |';
				  lf;
				  << '| --- | ---: |';
				  lf.
			  results do: [ :each |
					  (stream << '| ' << each key << ' | ' << (self textFor: each value))
						  << ' |';
						  lf ] ]
]

{ #category : 'accessing' }
WasmBenchmark >> results [

	^ results
]

{ #category : 'accessing' }
WasmBenchmark >> rounds [

	^ 7
]

{ #category : 'running' }
WasmBenchmark >> run [

	module := WasmModule fromText: self moduleText.
	instance := self instanceOf: module.
	unmeteredInstance := self instanceOf:
		                     (WasmModule
			                      fromText: self moduleText
			                      engine: (WasmEngine configuredWith: [ :configuration | configuration isMetered: false ])).
	self
		measureCalls;
		measureStart;
		measurePublishedModules;
		measureComputations.
	^ self report
]

{ #category : 'reporting' }
WasmBenchmark >> textFor: microseconds [

	microseconds < 1000 ifTrue: [ ^ (self twoDigits: microseconds) , ' microseconds' ].
	^ (self twoDigits: microseconds / 1000) , ' milliseconds'
]

{ #category : 'reporting' }
WasmBenchmark >> twoDigits: aNumber [
	"More digits would not be the same in the next run."

	aNumber >= 10 ifTrue: [ ^ aNumber rounded printString ].
	^ aNumber printShowingDecimalPlaces: 1
]
