"
I make and drop many resources in each way that there is, and look how often each of them ends. Half of the ways have an error, or a process that is ended in the middle.

A resource of the component is a thing here, and ends in a function of the component, which counts. A resource of Pharo is a blob, a WasmCountedObject that counts itself. I answer for the interface of the blobs.

Example, small:

	| check |
	check := WasmResourceCheck new.
	check run: 100.
	check report

After an error in the middle of a call, a component cannot run any more. So its things end with its memory, and only the blobs can be counted.

Instance variables:
- counts: a Bag of ways, with one element for each resource
- problems: a text for each thing that went wrong
- samples: the memory of the process in bytes, twenty times during the run
- library: a WasmCountingLibrary of my own
- engine: the engine of my components
- maker: the component that has things
- user: the component that uses blobs
- way: the selector of what runs
- blobs: the blobs of the way that runs
- action: what a component starts when it calls Pharo
"
Class {
	#name : 'WasmResourceCheck',
	#superclass : 'Object',
	#instVars : [
		'counts',
		'problems',
		'samples',
		'library',
		'engine',
		'maker',
		'user',
		'blobs',
		'action',
		'way'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'accessing' }
WasmResourceCheck >> allowedGrowth [
	"How many bytes the process can grow in the second half of a run. A resource that is forgotten takes some ten bytes, and a store much more."

	^ 5 * 1024 * 1024
]

{ #category : 'interface of the blobs' }
WasmResourceCheck >> blobMerge: aBlob right: anotherBlob [

	^ self newBlob: aBlob size + anotherBlob size
]

{ #category : 'private' }
WasmResourceCheck >> blobs: aCount breakWith: aBlock [
	"The block breaks an instance that has nine blobs already, and gets another one. Each of them ends once."

	aCount // 10 timesRepeat: [
			| instance |
			instance := self newUser.
			1 to: 9 do: [ :index | (instance at: 'keep') value: (self newBlob: index) ].
			aBlock value: (self newBlob: 10) value: instance.
			self expectEnds: 1.
			instance store close.
			self expectEnds: 1 ]
]

{ #category : 'private' }
WasmResourceCheck >> blobs: aCount end: aNumber do: aBlock [
	"The block uses one new blob, with the instance as its second argument."

	| instance |
	instance := self newUser.
	1 to: aCount do: [ :index | aBlock value: (self newBlob: index) value: instance ].
	self expectEnds: aNumber.
	self expect: 0 got: instance store components objects size
]

{ #category : 'blobs' }
WasmResourceCheck >> closeStoreWithBlobs: aCount [

	self blobs: aCount breakWith: [ :blob :instance |
			(instance at: 'keep') value: blob.
			instance store close ]
]

{ #category : 'things' }
WasmResourceCheck >> closeThings: aCount [

	self things: aCount do: [ :thing :instance |
			thing
				close;
				close ]
]

{ #category : 'private' }
WasmResourceCheck >> collectGarbage [
	"What C has for an object is released in a process of its own, after the object was collected."

	3 timesRepeat: [
			Smalltalk garbageCollect.
			20 milliSeconds wait ]
]

{ #category : 'things' }
WasmResourceCheck >> collectThings: aCount [
	"The garbage collector closes them."

	self things: aCount do: [ :thing :instance |  ]
]

{ #category : 'interface of the blobs' }
WasmResourceCheck >> dropBlob: aBlob [

	aBlob end
]

{ #category : 'private' }
WasmResourceCheck >> end: aBlock in: anInstance [
	"End the process of a call that never comes back from the component, once the component has begun."

	| process |
	process := aBlock fork.
	[ process isTerminated or: [ self isRunning: anInstance ] ] whileFalse: [ 1 milliSecond wait ].
	process terminate
]

{ #category : 'private' }
WasmResourceCheck >> endInPharo: aBlock [
	"End the process of a call while the component waits for a function of Pharo."

	| process arrived |
	arrived := Semaphore new.
	action := [
		          arrived signal.
		          Semaphore new wait ].
	process := aBlock fork.
	arrived wait.
	process terminate
]

{ #category : 'private' }
WasmResourceCheck >> expect: anObject got: anotherObject [

	anObject = anotherObject ifFalse: [
			problems add: ('{1} expected {2}, got {3}' format: {
						 way.
						 anObject.
						 anotherObject }) ]
]

{ #category : 'private' }
WasmResourceCheck >> expectEnds: aNumber [
	"How often each blob ended."

	blobs do: [ :each | self expect: aNumber got: each ends ]
]

{ #category : 'private' }
WasmResourceCheck >> fail: aBlock with: anErrorClass [
	"The call must end with this error."

	[
		aBlock value.
		problems add: 'There was no ' , anErrorClass name ]
		on: anErrorClass
		do: [ :error |  ]
]

{ #category : 'blobs' }
WasmResourceCheck >> failWithBlobs: aCount [
	"An error in a function of the blobs."

	action := [ 1 / 0 ].
	self blobs: aCount breakWith: [ :blob :instance | self fail: [ (instance at: 'note') value: blob ] with: ZeroDivide ]
]

{ #category : 'things' }
WasmResourceCheck >> failWithThings: aCount [
	"An error in a block of Pharo."

	action := [ 1 / 0 ].
	self things: aCount breakWith: [ :thing :instance | self fail: [ (instance at: 'hold') value: thing ] with: ZeroDivide ]
]

{ #category : 'blobs' }
WasmResourceCheck >> giveBlobs: aCount [

	self blobs: aCount end: 1 do: [ :blob :instance | self expect: blob size got: ((instance at: 'own-size') value: blob) ]
]

{ #category : 'things' }
WasmResourceCheck >> giveThings: aCount [
	"The component drops them itself."

	self things: aCount do: [ :thing :instance |
			((instance at: 'thing') at: 'take') value: thing.
			thing close ]
]

{ #category : 'accessing' }
WasmResourceCheck >> growth [
	"The first half only fills the free lists of the memory."

	^ samples last - (samples at: samples size // 2)
]

{ #category : 'initialization' }
WasmResourceCheck >> initialize [

	super initialize.
	counts := Bag new.
	problems := OrderedCollection new.
	samples := OrderedCollection new.
	blobs := OrderedCollection new.
	action := [ ].
	library := WasmCountingLibrary on: WasmLibrary find file.
	engine := WasmEngine on: (WasmRuntime on: library) configuration: WasmConfiguration new.
	maker := WasmComponent fromText: self makerText engine: engine.
	user := WasmComponent fromText: self userText engine: engine
]

{ #category : 'blobs' }
WasmResourceCheck >> interruptBlobs: aCount [

	self blobs: aCount breakWith: [ :blob :instance | self end: [ (instance at: 'turn') value: blob ] in: instance ]
]

{ #category : 'things' }
WasmResourceCheck >> interruptThings: aCount [

	self things: aCount breakWith: [ :thing :instance | self end: [ (instance at: 'turn') value: thing ] in: instance ]
]

{ #category : 'private' }
WasmResourceCheck >> isRunning: anInstance [

	^ anInstance store currentCall ifNil: [ false ] ifNotNil: [ :call | call isStarted ]
]

{ #category : 'blobs' }
WasmResourceCheck >> leaveBlobs: aCount [

	self blobs: aCount breakWith: [ :blob :instance | self endInPharo: [ (instance at: 'note') value: blob ] ]
]

{ #category : 'things' }
WasmResourceCheck >> leaveThings: aCount [

	self things: aCount breakWith: [ :thing :instance | self endInPharo: [ (instance at: 'hold') value: thing ] ]
]

{ #category : 'blobs' }
WasmResourceCheck >> lendBlobs: aCount [

	self blobs: aCount end: 0 do: [ :blob :instance | self expect: blob size got: ((instance at: 'borrow-size') value: blob) ]
]

{ #category : 'blobs' }
WasmResourceCheck >> makeBlobs: aCount [
	"The component asks for them, and drops them."

	| instance |
	action := [ ].
	instance := self newUser.
	1 to: aCount do: [ :index | (instance at: 'make-and-size') value: index ].
	self expect: aCount got: blobs size.
	self expectEnds: 1
]

{ #category : 'accessing' }
WasmResourceCheck >> makerText [
	"A component with a resource named thing. Its number is the resource itself, and count says how many ended."

	^ '(component
	(import "ask" (func $ask))
	(core func $ask (canon lower (func $ask)))
	(core module $d (global $n (mut i32) (i32.const 0)) (global $last (mut i32) (i32.const 0))
		(func (export "dtor") (param i32) (global.set $n (i32.add (global.get $n) (i32.const 1))) (global.set $last (local.get 0)))
		(func (export "count") (result i32) (global.get $n)))
	(core instance $d (instantiate $d))
	(type $r (resource (rep i32) (dtor (core func $d "dtor"))))
	(core func $new (canon resource.new $r))
	(core func $rep (canon resource.rep $r))
	(core func $drop (canon resource.drop $r))
	(core module $m
		(import "" "new" (func $new (param i32) (result i32)))
		(import "" "rep" (func $rep (param i32) (result i32)))
		(import "" "drop" (func $drop (param i32)))
		(import "" "ask" (func $ask))
		(func (export "make") (param i32) (result i32) (call $new (local.get 0)))
		(func (export "read") (param i32) (result i32) (local.get 0))
		(func (export "take") (param i32) (result i32) (call $rep (local.get 0)) (call $drop (local.get 0)))
		(func (export "pass") (param i32) (result i32) (local.get 0))
		(func (export "add") (param i32 i32) (result i32) (i32.add (local.get 0) (local.get 1)))
		(func (export "hold") (param i32) (call $ask))
		(func (export "turn") (param i32) (loop (br 0)))
		(func (export "fail") (param i32) unreachable))
	(core instance $m (instantiate $m (with "" (instance (export "new" (func $new)) (export "rep" (func $rep)) (export "drop" (func $drop)) (export "ask" (func $ask))))))
	(export $x "thing" (type $r))
	(func (export "[constructor]thing") (param "n" u32) (result (own $x)) (canon lift (core func $m "make")))
	(func (export "[method]thing.read") (param "self" (borrow $x)) (result u32) (canon lift (core func $m "read")))
	(func (export "[static]thing.take") (param "t" (own $x)) (result u32) (canon lift (core func $m "take")))
	(func (export "pass") (param "t" (own $x)) (result (own $x)) (canon lift (core func $m "pass")))
	(func (export "add") (param "t" (borrow $x)) (param "n" u32) (result u32) (canon lift (core func $m "add")))
	(func (export "hold") (param "t" (borrow $x)) (canon lift (core func $m "hold")))
	(func (export "turn") (param "t" (borrow $x)) (canon lift (core func $m "turn")))
	(func (export "fail") (param "t" (borrow $x)) (canon lift (core func $m "fail")))
	(func (export "count") (result u32) (canon lift (core func $d "count"))))'
]

{ #category : 'interface of the blobs' }
WasmResourceCheck >> newBlob: aNumber [

	^ blobs add: (WasmCountedObject size: aNumber)
]

{ #category : 'private' }
WasmResourceCheck >> newMaker [

	^ maker instantiateIn: (WasmStore on: engine) with: [ :given | given at: 'ask' do: [ action value ] ]
]

{ #category : 'private' }
WasmResourceCheck >> newUser [

	blobs := OrderedCollection new.
	^ user instantiateIn: (WasmStore on: engine) with: [ :given | given at: 'my:app/store' put: self ]
]

{ #category : 'interface of the blobs' }
WasmResourceCheck >> note: aBlob [

	action value
]

{ #category : 'accessing' }
WasmResourceCheck >> objectsLeft [
	"Only the engine and the two components must be there."

	| left |
	self collectGarbage.
	left := library left.
	#( engine 1 component 2 ) pairsDo: [ :kind :count |
		(left removeKey: kind ifAbsent: [ 0 ]) = count ifFalse: [ self error: 'The check lost what it needs: ' , kind ] ].
	^ left
]

{ #category : 'blobs' }
WasmResourceCheck >> passBlobs: aCount [
	"The component gives them back, so it does not drop them."

	self blobs: aCount end: 0 do: [ :blob :instance |
			(instance at: 'keep') value: blob.
			self expect: blob got: (instance at: 'give-back') value ]
]

{ #category : 'things' }
WasmResourceCheck >> passThings: aCount [
	"The component gives them back."

	self things: aCount do: [ :thing :instance | ((instance at: 'pass') value: thing) close ]
]

{ #category : 'accessing' }
WasmResourceCheck >> problems [

	^ problems
]

{ #category : 'blobs' }
WasmResourceCheck >> refuseBlobs: aCount [
	"The second argument is wrong, so the component does not get the blob."

	self
		blobs: aCount
		end: 0
		do: [ :blob :instance | self fail: [ (instance at: 'add') value: blob value: 'one' ] with: WasmValueError ]
]

{ #category : 'things' }
WasmResourceCheck >> refuseThings: aCount [
	"The second argument is wrong, so the component does not run."

	self things: aCount do: [ :thing :instance |
			self fail: [ (instance at: 'add') value: thing value: 'one' ] with: WasmValueError.
			thing close ]
]

{ #category : 'accessing' }
WasmResourceCheck >> report [

	^ String streamContents: [ :stream |
			  self ways do: [ :each |
					  stream
						  << (counts occurrencesOf: each) asString;
						  << ' ';
						  << each allButLast;
						  lf ].
			  stream
				  << ('{1} problems' format: { problems size });
				  lf.
			  problems asSet do: [ :each |
					  stream
						  << each;
						  lf ].
			  stream
				  << 'Not released in Wasmtime: ';
				  << self objectsLeft asString;
				  lf.
			  stream << 'Memory of the process in MB: '.
			  samples do: [ :each | stream << (each / 1048576) rounded asString ] separatedBy: [ stream space ].
			  stream lf ]
]

{ #category : 'running' }
WasmResourceCheck >> run [
	"Signal an error when something went wrong."

	self run: 100000.
	(problems isEmpty and: [ self objectsLeft isEmpty and: [ self growth < self allowedGrowth ] ]) ifFalse: [
		self error: self report ].
	^ self report
]

{ #category : 'running' }
WasmResourceCheck >> run: aCount [
	"The number is for each way. It is rounded up to make twenty equal rounds, of ten resources at least."

	20 timesRepeat: [ self runRound: (aCount / 20 roundUpTo: 10) ]
]

{ #category : 'running' }
WasmResourceCheck >> runRound: aCount [

	self ways do: [ :each |
			way := each.
			self perform: way with: aCount.
			counts add: way withOccurrences: aCount ].
	blobs := OrderedCollection new.
	self collectGarbage.
	samples add: WasmProcessMemory new residentBytes
]

{ #category : 'private' }
WasmResourceCheck >> things: aCount breakWith: aBlock [
	"The block breaks an instance that has ten things. They are closed by this, and to close them again does nothing."

	aCount // 10 timesRepeat: [
			| instance things |
			instance := self newMaker.
			things := (1 to: 10) collect: [ :index | (instance at: 'thing') value: index ].
			aBlock value: things last value: instance.
			self expect: false got: (things anySatisfy: [ :each | each isOpen ]).
			things do: [ :each | each close ] ]
]

{ #category : 'private' }
WasmResourceCheck >> things: aCount do: aBlock [
	"The block ends each thing, with the instance as its second argument. The component says how many there were."

	| instance |
	instance := self newMaker.
	1 to: aCount do: [ :index | aBlock value: ((instance at: 'thing') value: index) value: instance ].
	self collectGarbage.
	self expect: aCount got: (instance at: 'count') value
]

{ #category : 'blobs' }
WasmResourceCheck >> trapWithBlobs: aCount [

	self blobs: aCount breakWith: [ :blob :instance | self fail: [ (instance at: 'fail') value: blob ] with: WasmTrap ]
]

{ #category : 'things' }
WasmResourceCheck >> trapWithThings: aCount [

	self things: aCount breakWith: [ :thing :instance | self fail: [ (instance at: 'fail') value: thing ] with: WasmTrap ]
]

{ #category : 'accessing' }
WasmResourceCheck >> userText [
	"A component that gets blobs of Pharo, and calls their functions."

	^ '(component
	(import "my:app/store" (instance $s
		(export "blob" (type $b (sub resource)))
		(export "[constructor]blob" (func (param "size" u32) (result (own $b))))
		(export "[method]blob.size" (func (param "self" (borrow $b)) (result u32)))
		(export "[static]blob.merge" (func (param "left" (own $b)) (param "right" (own $b)) (result (own $b))))
		(export "note" (func (param "it" (borrow $b))))))
	(alias export $s "blob" (type $b))
	(core func $new (canon lower (func $s "[constructor]blob")))
	(core func $size (canon lower (func $s "[method]blob.size")))
	(core func $merge (canon lower (func $s "[static]blob.merge")))
	(core func $note (canon lower (func $s "note")))
	(core func $drop (canon resource.drop $b))
	(core module $m
		(import "" "new" (func $new (param i32) (result i32)))
		(import "" "size" (func $size (param i32) (result i32)))
		(import "" "merge" (func $merge (param i32 i32) (result i32)))
		(import "" "note" (func $note (param i32)))
		(import "" "drop" (func $drop (param i32)))
		(global $kept (mut i32) (i32.const 0))
		(func (export "make-and-size") (param i32) (result i32) (local i32) (local.set 1 (call $new (local.get 0))) (call $note (local.get 1)) (call $size (local.get 1)) (call $drop (local.get 1)))
		(func (export "own-size") (param i32) (result i32) (call $size (local.get 0)) (call $drop (local.get 0)))
		(func (export "borrow-size") (param i32) (result i32) (call $size (local.get 0)) (call $drop (local.get 0)))
		(func (export "keep") (param i32) (global.set $kept (local.get 0)))
		(func (export "give-back") (result i32) (global.get $kept))
		(func (export "merge") (param i32 i32) (result i32) (call $merge (local.get 0) (local.get 1)))
		(func (export "add") (param i32 i32) (result i32) (call $size (local.get 0)) (local.get 1) (i32.add) (call $drop (local.get 0)))
		(func (export "note") (param i32) (call $note (local.get 0)) (call $drop (local.get 0)))
		(func (export "turn") (param i32) (loop (br 0)))
		(func (export "fail") (param i32) unreachable))
	(core instance $m (instantiate $m (with "" (instance (export "new" (func $new)) (export "size" (func $size)) (export "merge" (func $merge)) (export "note" (func $note)) (export "drop" (func $drop))))))
	(func (export "make-and-size") (param "n" u32) (result u32) (canon lift (core func $m "make-and-size")))
	(func (export "own-size") (param "b" (own $b)) (result u32) (canon lift (core func $m "own-size")))
	(func (export "borrow-size") (param "b" (borrow $b)) (result u32) (canon lift (core func $m "borrow-size")))
	(func (export "keep") (param "b" (own $b)) (canon lift (core func $m "keep")))
	(func (export "give-back") (result (own $b)) (canon lift (core func $m "give-back")))
	(func (export "merge") (param "l" (own $b)) (param "r" (own $b)) (result (own $b)) (canon lift (core func $m "merge")))
	(func (export "add") (param "b" (own $b)) (param "n" u32) (result u32) (canon lift (core func $m "add")))
	(func (export "note") (param "b" (own $b)) (canon lift (core func $m "note")))
	(func (export "turn") (param "b" (own $b)) (canon lift (core func $m "turn")))
	(func (export "fail") (param "b" (own $b)) (canon lift (core func $m "fail"))))'
]

{ #category : 'accessing' }
WasmResourceCheck >> ways [
	"Each one is a message with the number of resources."

	^ #( #closeThings: #collectThings: #giveThings: #passThings: #refuseThings: #trapWithThings: #failWithThings: #leaveThings:
	     #interruptThings: #makeBlobs: #giveBlobs: #lendBlobs: #passBlobs: #refuseBlobs: #trapWithBlobs: #failWithBlobs:
	     #leaveBlobs: #interruptBlobs: #closeStoreWithBlobs: )
]
