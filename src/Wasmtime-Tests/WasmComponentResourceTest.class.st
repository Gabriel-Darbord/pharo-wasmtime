"
I test the resources that a component has, and those that Pharo gives to it. The components are those of WasmResourceCheck: the first one has things, the second one gets blobs. Example:

	WasmComponentResourceTest run: #testCloseOnce
"
Class {
	#name : 'WasmComponentResourceTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'check',
		'instance',
		'action'
	],
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'support' }
WasmComponentResourceTest >> blob: aNumber [

	^ WasmCountedObject size: aNumber
]

{ #category : 'support' }
WasmComponentResourceTest >> blobsOfTheStore [
	"The objects of Pharo that the component has now."

	^ instance store components objects asArray
]

{ #category : 'support' }
WasmComponentResourceTest >> countOfEnds [
	"How many things ended, as the component counted them."

	^ (instance at: 'count') value
]

{ #category : 'running' }
WasmComponentResourceTest >> setUp [

	super setUp.
	self needLibrary.
	check := WasmResourceCheck new.
	action := [ ]
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobAfterAWrongArgument [

	| blob |
	self useBlobs.
	blob := self blob: 5.
	self should: [ (instance at: 'add') value: blob value: 'one' ] raise: WasmValueError.
	self assert: blob ends equals: 0.
	self assertEmpty: self blobsOfTheStore.
	self should: [ (instance at: 'keep') value: nil ] raise: WasmValueError
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobIsGiven [

	| blob |
	self useBlobs.
	blob := self blob: 5.
	(instance at: 'keep') value: blob.
	self assert: self blobsOfTheStore equals: { blob }.
	self assert: blob ends equals: 0.
	self assert: (instance at: 'give-back') value identicalTo: blob.
	self assert: blob ends equals: 0.
	self assertEmpty: self blobsOfTheStore.
	self assert: ((instance at: 'own-size') value: blob) equals: 5.
	self assert: blob ends equals: 1
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobIsLent [

	| blob |
	self useBlobs.
	blob := self blob: 5.
	self assert: ((instance at: 'borrow-size') value: blob) equals: 5.
	self assert: blob ends equals: 0.
	self assertEmpty: self blobsOfTheStore
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobIsMadeAndDropped [

	| noted |
	self useBlobs.
	action := [ :blob | noted := blob ].
	self assert: ((instance at: 'make-and-size') value: 5) equals: 5.
	self assert: noted size equals: 5.
	self assert: noted ends equals: 1.
	self assertEmpty: self blobsOfTheStore
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobOfAProcessThatEndsAtAnyMoment [
	"The component gets the blob at its beginning, and it ends once. Before that, nothing happened and the component can go on."

	| blob process |
	0 to: 60 do: [ :turns |
			self useBlobs.
			blob := self blob: 5.
			process := [ (instance at: 'turn') value: blob ] fork.
			turns // 10 timesRepeat: [ Processor yield ].
			process terminate.
			instance store components isBroken
				ifTrue: [ self assert: blob ends equals: 1 ]
				ifFalse: [
						self assert: blob ends equals: 0.
						(instance at: 'keep') value: blob ].
			instance store close.
			self assert: blob ends equals: 1 ]
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobsAfterAnError [
	"The component cannot drop them any more, so Pharo does it."

	| kept given |
	self useBlobs.
	kept := self blob: 5.
	given := self blob: 6.
	(instance at: 'keep') value: kept.
	action := [ 1 / 0 ].
	self should: [ (instance at: 'note') value: given ] raise: ZeroDivide.
	self assert: kept ends equals: 1.
	self assert: given ends equals: 1.
	instance store close.
	self assert: kept ends equals: 1
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testBlobsOfAClosedStore [

	| blob |
	self useBlobs.
	blob := self blob: 5.
	(instance at: 'keep') value: blob.
	instance store close.
	self assert: blob ends equals: 1
]

{ #category : 'tests' }
WasmComponentResourceTest >> testCheck [
	"Each way to make and end a resource, in small."

	self timeLimit: 2 minutes.
	check runRound: 10.
	self assertEmpty: check problems.
	self assertEmpty: check objectsLeft.
	self assert: (check report includesSubstring: '10 leaveBlobs')
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testCloseOnce [

	| thing |
	self useThings.
	thing := self thing: 7.
	self assert: self countOfEnds equals: 0.
	thing close.
	self deny: thing isOpen.
	self assert: self countOfEnds equals: 1.
	thing close.
	self assert: self countOfEnds equals: 1.
	self
		should: [ (thing at: 'read') value ]
		raise: WasmValueError
		whoseDescriptionIncludes: 'closed or was given away'
		description: 'It says why'.
	self assert: thing printString equals: 'a WasmResource(thing, closed)'
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testCompiledComponentDropsItsThings [
	"The function that drops them is in the compiled code. Code that was compiled without me does not have it."

	| component |
	component := WasmComponent fromText: check makerText.
	component exports keysDo: [ :each | self deny: (each includesSubstring: 'pharo') ].
	instance := (WasmComponent fromCompiledBytes: component compiledBytes engine: WasmEngine default) instantiateWith: [ :given |
		            given at: 'ask' do: [ ] ].
	(self thing: 7) close.
	self assert: self countOfEnds equals: 1
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testErrorAtTheEndOfABlob [
	"It comes out of the call that dropped the blob. The other blobs end as well."

	| ended |
	ended := OrderedCollection new.
	instance := (WasmComponent fromText: check userText) instantiateWith: [ :given |
			            given
				            at: 'my:app/store' put: check;
				            at: 'my:app/store' at: '[resource-drop]blob' do: [ :size |
						            ended add: size.
						            1 / 0 ] ].
	(instance at: 'keep') value: 5.
	(instance at: 'keep') value: 6.
	self should: [ instance store close ] raise: ZeroDivide.
	self assert: ended asArray equals: #( 5 6 )
]

{ #category : 'tests - of Pharo' }
WasmComponentResourceTest >> testStaticFunction [

	self useBlobs.
	self assert: ((instance at: 'merge') value: (self blob: 5) value: (self blob: 6)) size equals: 11.
	self assertEmpty: self blobsOfTheStore
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThing [

	| thing |
	self useThings.
	self assert: (instance at: 'thing') names asArray equals: #( 'take' ).
	self assert: (instance at: 'thing') numArgs equals: 1.
	thing := self thing: 7.
	self assert: thing names asArray equals: #( 'read' ).
	self assert: (thing at: 'read') value equals: 7.
	self assert: thing type name equals: 'thing'.
	self assert: thing printString equals: 'a WasmResource(thing)'
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingAfterATrap [
	"The component is gone, and its things with it."

	| thing |
	self useThings.
	thing := self thing: 7.
	self should: [ (instance at: 'fail') value: thing ] raise: WasmTrap.
	self deny: thing isOpen.
	thing close
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingAfterAWrongArgument [
	"The component did not run, so the thing is as it was."

	| thing |
	self useThings.
	thing := self thing: 7.
	self should: [ (instance at: 'add') value: thing value: 'one' ] raise: WasmValueError.
	self assert: ((instance at: 'add') value: thing value: 1) equals: 8
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingAfterTheStore [

	| thing |
	self useThings.
	thing := self thing: 7.
	instance store close.
	self deny: thing isOpen.
	thing close.
	self should: [ (thing at: 'read') value ] raise: WasmClosedError
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingComesBack [

	| thing other |
	self useThings.
	thing := self thing: 7.
	other := (instance at: 'pass') value: thing.
	self deny: thing isOpen.
	self assert: (other at: 'read') value equals: 7.
	self assert: self countOfEnds equals: 0.
	other close.
	self assert: self countOfEnds equals: 1
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingInAnInterface [
	"The function that drops it finds the way into the interface."

	| things thing |
	instance := (WasmComponent fromText: '(component
	(type $r (resource (rep i32)))
	(core func $new (canon resource.new $r))
	(core module $code
		(import "" "new" (func $new (param i32) (result i32)))
		(func (export "new") (param i32) (result i32) (call $new (local.get 0)))
		(func (export "read") (param i32) (result i32) (local.get 0)))
	(core instance $code (instantiate $code (with "" (instance (export "new" (func $new))))))
	(func $make (param "n" u32) (result (own $r)) (canon lift (core func $code "new")))
	(func $read (param "self" (borrow $r)) (result u32) (canon lift (core func $code "read")))
	(component $inner
		(import "thing" (type $x (sub resource)))
		(import "make" (func $make (param "n" u32) (result (own $x))))
		(import "read" (func $read (param "self" (borrow $x)) (result u32)))
		(export $y "thing" (type $x))
		(export "[constructor]thing" (func $make) (func (param "n" u32) (result (own $y))))
		(export "[method]thing.read" (func $read) (func (param "self" (borrow $y)) (result u32))))
	(instance $i (instantiate $inner (with "thing" (type $r)) (with "make" (func $make)) (with "read" (func $read))))
	(export "my:app/things@0.1.0" (instance $i)))') instantiate.
	things := instance at: 'my:app/things'.
	thing := (things at: 'thing') value: 9.
	self assert: (thing at: 'read') value equals: 9.
	thing close.
	self deny: thing isOpen
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingIsCollected [
	"The component drops it before its next call."

	self useThings.
	self thing: 7.
	check collectGarbage.
	self assert: self countOfEnds equals: 1.
	check collectGarbage.
	self assert: self countOfEnds equals: 1
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingIsGivenAway [

	| thing |
	self useThings.
	thing := self thing: 7.
	self assert: (((instance at: 'thing') at: 'take') value: thing) equals: 7.
	self deny: thing isOpen.
	self assert: self countOfEnds equals: 1.
	thing close.
	self assert: self countOfEnds equals: 1.
	self should: [ ((instance at: 'thing') at: 'take') value: thing ] raise: WasmValueError
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingOfAnotherInstance [

	| thing |
	self useThings.
	thing := self thing: 7.
	self useThings.
	self should: [ (instance at: 'pass') value: thing ] raise: WasmValueError.
	self should: [ (instance at: 'pass') value: 7 ] raise: WasmValueError.
	self should: [ (instance at: 'pass') value: nil ] raise: WasmValueError
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingWhileItIsLent [
	"A call that is not over uses it."

	| thing |
	self useThings.
	thing := self thing: 7.
	action := [
		          self should: [ thing close ] raise: WasmError.
		          self should: [ (instance at: 'pass') value: thing ] raise: WasmValueError.
		          self assert: (thing at: 'read') value equals: 7 ].
	(instance at: 'hold') value: thing.
	thing close.
	self assert: self countOfEnds equals: 1
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingWithAnotherName [
	"An interface can give another name to the resource of another one."

	| thing |
	instance := (WasmComponent fromText: self thingComponentText) instantiate.
	thing := ((instance at: 'my:app/three') at: 'item') value: 5.
	self assert: (thing at: 'read') value equals: 1005.
	thing close.
	self deny: thing isOpen
]

{ #category : 'tests - of the component' }
WasmComponentResourceTest >> testThingsWithTheSameName [

	| thing |
	instance := (WasmComponent fromText: self thingComponentText) instantiate.
	#( 'my:app/one' 1001 'my:app/two' 2001 ) pairsDo: [ :name :number |
			thing := ((instance at: name) at: 'thing') value: 1.
			self assert: thing names asArray equals: #( 'read' ).
			self assert: (thing at: 'read') value equals: number.
			thing close.
			self deny: thing isOpen ]
]

{ #category : 'support' }
WasmComponentResourceTest >> thing: aNumber [

	^ (instance at: 'thing') value: aNumber
]

{ #category : 'support' }
WasmComponentResourceTest >> thingComponentText [
	"Two interfaces, each with a resource thing of its own. A third one has the resource of the first one, which it calls item."

	^ '(component
	(type $r (resource (rep i32)))
	(type $s (resource (rep i32)))
	(core func $new-r (canon resource.new $r))
	(core func $new-s (canon resource.new $s))
	(core module $code
		(import "" "new-r" (func $r (param i32) (result i32)))
		(import "" "new-s" (func $s (param i32) (result i32)))
		(func (export "new-r") (param i32) (result i32) (call $r (local.get 0)))
		(func (export "new-s") (param i32) (result i32) (call $s (local.get 0)))
		(func (export "read-r") (param i32) (result i32) (i32.add (local.get 0) (i32.const 1000)))
		(func (export "read-s") (param i32) (result i32) (i32.add (local.get 0) (i32.const 2000))))
	(core instance $code (instantiate $code (with "" (instance (export "new-r" (func $new-r)) (export "new-s" (func $new-s))))))
	(func $make-r (param "n" u32) (result (own $r)) (canon lift (core func $code "new-r")))
	(func $make-s (param "n" u32) (result (own $s)) (canon lift (core func $code "new-s")))
	(func $read-r (param "self" (borrow $r)) (result u32) (canon lift (core func $code "read-r")))
	(func $read-s (param "self" (borrow $s)) (result u32) (canon lift (core func $code "read-s")))
	(component $things
		(import "thing" (type $x (sub resource)))
		(import "make" (func $make (param "n" u32) (result (own $x))))
		(import "read" (func $read (param "self" (borrow $x)) (result u32)))
		(export $y "thing" (type $x))
		(export "[constructor]thing" (func $make) (func (param "n" u32) (result (own $y))))
		(export "[method]thing.read" (func $read) (func (param "self" (borrow $y)) (result u32))))
	(component $items
		(import "thing" (type $x (sub resource)))
		(import "make" (func $make (param "n" u32) (result (own $x))))
		(export $y "item" (type $x))
		(export "[constructor]item" (func $make) (func (param "n" u32) (result (own $y)))))
	(instance $one (instantiate $things (with "thing" (type $r)) (with "make" (func $make-r)) (with "read" (func $read-r))))
	(instance $two (instantiate $things (with "thing" (type $s)) (with "make" (func $make-s)) (with "read" (func $read-s))))
	(instance $three (instantiate $items (with "thing" (type $r)) (with "make" (func $make-r))))
	(export "my:app/one" (instance $one))
	(export "my:app/two" (instance $two))
	(export "my:app/three" (instance $three)))'
]

{ #category : 'support' }
WasmComponentResourceTest >> useBlobs [

	instance := (WasmComponent fromText: check userText) instantiateWith: [ :given |
			            given
				            at: 'my:app/store' put: check;
				            at: 'my:app/store' at: 'note' do: [ :blob | action cull: blob ] ]
]

{ #category : 'support' }
WasmComponentResourceTest >> useThings [

	instance := (WasmComponent fromText: check makerText) instantiateWith: [ :given | given at: 'ask' do: [ action value ] ]
]
