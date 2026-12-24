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

{ #category : 'values' }
WasmBenchmark >> echoNumbers: someIntegers in: anInstance [
	"With a module, by hand."

	| memory bytes address pair |
	memory := anInstance at: 'memory'.
	bytes := ByteArray new: someIntegers size * 4.
	someIntegers withIndexDo: [ :each :index | bytes unsignedLongAt: index - 1 * 4 + 1 put: each bigEndian: false ].
	address := (anInstance at: 'realloc') valueWithArguments: {
			           0.
			           0.
			           4.
			           bytes size }.
	memory bytesAt: address put: bytes.
	pair := (anInstance at: 'echo') value: address value: someIntegers size.
	bytes := memory bytesAt: (memory uint32AtOffset: pair) size: (memory uint32AtOffset: pair + 4) * 4.
	(anInstance at: 'free') value: pair.
	^ (1 to: bytes size // 4) collect: [ :index | bytes unsignedLongAt: index - 1 * 4 + 1 bigEndian: false ]
]

{ #category : 'values' }
WasmBenchmark >> echoText: aString in: anInstance [
	"With a module, by hand. A component does the same for a function that takes a string and answers one."

	| memory bytes address pair |
	memory := anInstance at: 'memory'.
	bytes := aString utf8Encoded.
	address := (anInstance at: 'realloc') valueWithArguments: {
			           0.
			           0.
			           1.
			           bytes size }.
	memory bytesAt: address put: bytes.
	pair := (anInstance at: 'echo') value: address value: bytes size.
	^ [ memory stringAt: (memory uint32AtOffset: pair) size: (memory uint32AtOffset: pair + 4) ] ensure: [
		  (anInstance at: 'free') value: pair ]
]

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

{ #category : 'accessing' }
WasmBenchmark >> manyNumbers [

	^ 100000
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

	| code bytes compiled |
	code := aPublishedModule moduleClass.
	bytes := aPublishedModule file binaryReadStreamDo: [ :stream | stream upToEnd ].
	compiled := aPublishedModule module compiledBytes.
	self
		measure: ('Compile {1}, {2}' format: {
					 aPublishedModule name.
					 (self textForSize: bytes size) })
		times: 1
		do: [ (code fromBytes: bytes) close ].
	self
		measure: ('Load {1} from its compiled code' format: { aPublishedModule name })
		times: 1
		do: [ (code fromCompiledBytes: compiled engine: aPublishedModule module engine) close ]
]

{ #category : 'measuring' }
WasmBenchmark >> measurePublishedModules [

	self publishedModules do: [ :each | self measurePublishedModule: each ]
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

{ #category : 'measuring' }
WasmBenchmark >> measureValues [
	"The same work with a component and with a module."

	self measureValuesOfComponent: (WasmComponent fromText: self valueComponentText) instantiate.
	self measureValuesOfModule: (WasmModule fromText: ('(module{1})' format: { self valueCodeText })) instantiate
]

{ #category : 'measuring' }
WasmBenchmark >> measureValuesOfComponent: anInstance [
	"scripts/measure_values.py does the same from Python."

	| add echoText echoNumbers numbers |
	add := anInstance at: 'add'.
	echoText := anInstance at: 'echo-text'.
	echoNumbers := anInstance at: 'echo-numbers'.
	numbers := (1 to: self manyNumbers) asArray.
	self measure: 'A component adds two numbers' times: 10000 do: [ 10000 timesRepeat: [ add value: 40 value: 2 ] ].
	self measure: 'A component gives a short text back' times: 1000 do: [ 1000 timesRepeat: [ echoText value: self shortText ] ].
	self measure: 'A component gives a list of 100,000 numbers back' times: 1 do: [ echoNumbers value: numbers ]
]

{ #category : 'measuring' }
WasmBenchmark >> measureValuesOfModule: anInstance [

	| add numbers |
	add := anInstance at: 'add'.
	numbers := (1 to: self manyNumbers) asArray.
	self measure: 'A module adds two numbers' times: 10000 do: [ 10000 timesRepeat: [ add value: 40 value: 2 ] ].
	self
		measure: 'A module gives a short text back, by hand'
		times: 1000
		do: [ 1000 timesRepeat: [ self echoText: self shortText in: anInstance ] ].
	self measure: 'A module gives a list of 100,000 numbers back, by hand' times: 1 do: [ self echoNumbers: numbers in: anInstance ]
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

{ #category : 'accessing' }
WasmBenchmark >> publishedModules [
	"Those that were downloaded or installed, programs and components."

	^ (WasmPublishedModule allSubclasses asArray reject: [ :each | each isAbstract ] thenCollect: [ :each | each new ]) select: [
		  :each | each file exists ]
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
		measureValues;
		measureStart;
		measurePublishedModules;
		measureComputations.
	^ self report
]

{ #category : 'accessing' }
WasmBenchmark >> shortText [

	^ 'Hello from Pharo'
]

{ #category : 'reporting' }
WasmBenchmark >> textFor: microseconds [

	microseconds < 1000 ifTrue: [ ^ (self twoDigits: microseconds) , ' microseconds' ].
	^ (self twoDigits: microseconds / 1000) , ' milliseconds'
]

{ #category : 'reporting' }
WasmBenchmark >> textForSize: aNumber [

	aNumber < 1000000 ifTrue: [ ^ (self twoDigits: aNumber / 1000) , ' kB' ].
	^ (self twoDigits: aNumber / 1000000) , ' MB'
]

{ #category : 'reporting' }
WasmBenchmark >> twoDigits: aNumber [
	"More digits would not be the same in the next run."

	aNumber >= 10 ifTrue: [ ^ aNumber rounded printString ].
	^ aNumber printShowingDecimalPlaces: 1
]

{ #category : 'accessing' }
WasmBenchmark >> valueCodeText [
	"What a component and a module do with the same values: add two numbers, and answer a text or a list as it is. The memory is given out from its beginning to its end, and is free again after each call."

	^ '
	(memory (export "memory") 1)
	(global $free (mut i32) (i32.const 1024))
	(func (export "add") (param i32 i32) (result i32) (i32.add (local.get 0) (local.get 1)))
	(func (export "echo") (param $address i32) (param $size i32) (result i32)
		(i32.store (i32.const 0) (local.get $address))
		(i32.store (i32.const 4) (local.get $size))
		(i32.const 0))
	(func (export "realloc") (param $old i32) (param $oldSize i32) (param $align i32) (param $size i32) (result i32)
		(local $new i32)
		(local.set $new (i32.and
			(i32.add (global.get $free) (i32.sub (local.get $align) (i32.const 1)))
			(i32.sub (i32.const 0) (local.get $align))))
		(global.set $free (i32.add (local.get $new) (local.get $size)))
		(if (i32.gt_u (global.get $free) (i32.mul (memory.size) (i32.const 65536)))
			(then (if (i32.eq (i32.const -1)
				(memory.grow (i32.add (i32.const 1) (i32.shr_u (local.get $size) (i32.const 16)))))
				(then unreachable))))
		(local.get $new))
	(func (export "free") (param i32) (global.set $free (i32.const 1024)))'
]

{ #category : 'accessing' }
WasmBenchmark >> valueComponentText [

	^ '(component
	(core module $code{1})
	(core instance $code (instantiate $code))
	(alias core export $code "memory" (core memory $memory))
	(alias core export $code "realloc" (core func $realloc))
	(alias core export $code "free" (core func $free))
	(func (export "add") (param "a" u32) (param "b" u32) (result u32) (canon lift (core func $code "add")))
	(func (export "echo-text") (param "text" string) (result string)
		(canon lift (core func $code "echo") (memory $memory) (realloc $realloc) (post-return $free)))
	(func (export "echo-numbers") (param "numbers" (list u32)) (result (list u32))
		(canon lift (core func $code "echo") (memory $memory) (realloc $realloc) (post-return $free))))' format: { self valueCodeText }
]
