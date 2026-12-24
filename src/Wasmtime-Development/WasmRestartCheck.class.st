"
I check what happens to modules, components, instances, resources and running calls when the image is saved and started again. The memory of Wasmtime is gone then. A unit test cannot do that, so I work in two steps, each in a process of its own. The script scripts/check_restart.sh does them with a copy of an image:

	pharo copy.image eval --save ""WasmRestartCheck prepare""
	pharo copy.image eval ""WasmRestartCheck verify""

Class-side variable:
- check: the one that the first step leaves for the second one

Instance variables:
- module, instance, component, componentInstance: open when the image is saved
- thing: a resource of the component, open when the image is saved
- compiled, compiledComponent: the compiled code of the module and of the component, as bytes of Pharo
- results: what the calls that ran during the save ended with
- processes: the processes of these calls

"
Class {
	#name : 'WasmRestartCheck',
	#superclass : 'Object',
	#instVars : [
		'module',
		'instance',
		'compiled',
		'results',
		'processes',
		'component',
		'componentInstance',
		'compiledComponent',
		'thing'
	],
	#classInstVars : [
		'check'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'checking' }
WasmRestartCheck class >> prepare [

	check := self new.
	check prepare.
	^ 'Ready to be saved and started again'
]

{ #category : 'checking' }
WasmRestartCheck class >> verify [

	check verify.
	check := nil.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	^ 'The restart check passed'
]

{ #category : 'accessing' }
WasmRestartCheck >> componentText [

	^ '(component
	(import "pause" (func $pause))
	(core func $pause (canon lower (func $pause)))
	(type $r (resource (rep i32)))
	(core func $new (canon resource.new $r))
	(core module $code
		(import "" "new" (func $new (param i32) (result i32)))
		(import "" "pause" (func $pause))
		(func (export "new") (param i32) (result i32) (call $new (local.get 0)))
		(func (export "read") (param i32) (result i32) (local.get 0))
		(func (export "pause") (call $pause))
		(func (export "loop") (loop $again (br $again))))
	(core instance $code (instantiate $code
		(with "" (instance (export "new" (func $new)) (export "pause" (func $pause))))))
	(export $thing "thing" (type $r))
	(func (export "[constructor]thing") (param "number" u32) (result (own $thing)) (canon lift (core func $code "new")))
	(func (export "[method]thing.read") (param "self" (borrow $thing)) (result u32) (canon lift (core func $code "read")))
	(func (export "pause") (canon lift (core func $code "pause")))
	(func (export "loop") (canon lift (core func $code "loop"))))'
]

{ #category : 'accessing' }
WasmRestartCheck >> moduleText [

	^ '(module
	(import "pharo" "pause" (func $pause))
	(memory (export "memory") 1)
	(table (export "table") 1 externref)
	(global (export "global") (mut i32) (i32.const 7))
	(func (export "add") (param i32 i32) (result i32) (i32.add (local.get 0) (local.get 1)))
	(func (export "pause") (call $pause))
	(func (export "loop") (loop $again (br $again))))'
]

{ #category : 'private' }
WasmRestartCheck >> newInstanceOf: aModule [

	^ aModule instantiateWith: [ :imports | imports at: 'pharo' at: 'pause' do: [ 1 second wait ] ]
]

{ #category : 'private' }
WasmRestartCheck >> newInstanceOfComponent: aComponent [

	^ aComponent instantiateWith: [ :given | given at: 'pause' do: [ 1 second wait ] ]
]

{ #category : 'running' }
WasmRestartCheck >> prepare [
	"Leave everything open, and four calls that run: in a module and in a component, one computes, and one waits for Pharo."

	module := WasmModule fromText: self moduleText.
	compiled := module compiledBytes.
	instance := self newInstanceOf: module.
	self use: instance.
	component := WasmComponent fromText: self componentText.
	compiledComponent := component compiledBytes.
	componentInstance := self newInstanceOfComponent: component.
	thing := self useComponent: componentInstance.
	results := OrderedCollection new.
	processes := #( 'loop' 'pause' ) flatCollect: [ :name |
			             {
				             (self startCall: ((self newInstanceOf: module) at: name)).
				             (self startCall: ((self newInstanceOfComponent: component) at: name)) } ].
	200 milliSeconds wait
]

{ #category : 'private' }
WasmRestartCheck >> shouldBeClosed: aBlock [

	aBlock
		on: WasmClosedError
		do: [ :error | ^ self ].
	self error: 'Something from before the restart was used: ' , aBlock sourceNode formattedCode
]

{ #category : 'private' }
WasmRestartCheck >> startCall: aFunction [
	"Answer the process of a call that keeps how it ended."

	^ [
		  results add: ([ aFunction value ]
				   on: Error
				   do: [ :error | error class name ]) ] forkAt: Processor userBackgroundPriority
]

{ #category : 'private' }
WasmRestartCheck >> use: anInstance [

	| memory |
	((anInstance at: 'add') value: 40 value: 2) = 42 ifFalse: [ self error: 'The module answered another number' ].
	memory := anInstance at: 'memory'.
	memory uint32AtOffset: 100 put: 5.
	(memory uint32AtOffset: 100) = 5 ifFalse: [ self error: 'The memory holds another number' ].
	(anInstance at: 'table') at: 0 put: self.
	((anInstance at: 'table') at: 0) == self ifFalse: [ self error: 'The table holds another object' ].
	(anInstance at: 'global') value: 8
]

{ #category : 'private' }
WasmRestartCheck >> useComponent: anInstance [
	"Answer a resource that is still open."

	| new |
	new := (anInstance at: 'thing') value: 7.
	(new at: 'read') value = 7 ifFalse: [ self error: 'The resource holds another number' ].
	^ new
]

{ #category : 'running' }
WasmRestartCheck >> verify [
	"What is from before signals an error, and new modules and components work."

	(module isOpen or: [ instance store isOpen or: [ component isOpen or: [ thing isOpen ] ] ]) ifTrue: [
		self error: 'The image was not started again' ].
	self verifyClosed.
	self verifyClosedComponent.
	self verifyNew.
	self verifyRunningCalls.
	thing close.
	component close.
	componentInstance store close.
	module close.
	instance store close.
	module := instance := component := componentInstance := thing := nil.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	self verifyNew
]

{ #category : 'running' }
WasmRestartCheck >> verifyClosed [

	{
		[ self newInstanceOf: module ].
		[ module compiledBytes ].
		[ (instance at: 'add') value: 1 value: 2 ].
		[ (instance at: 'memory') uint32AtOffset: 100 ].
		[ (instance at: 'memory') uint32AtOffset: 100 put: 1 ].
		[ (instance at: 'table') at: 0 ].
		[ (instance at: 'global') value ].
		[ instance store fuel: 10 ].
		[ instance store collectGarbage ] } do: [ :each | self shouldBeClosed: each ].
	module exports size = 6 ifFalse: [ self error: 'The exports of the module are gone' ].
	module printString.
	instance printString
]

{ #category : 'running' }
WasmRestartCheck >> verifyClosedComponent [

	{
		[ self newInstanceOfComponent: component ].
		[ component compiledBytes ].
		[ (componentInstance at: 'thing') value: 1 ].
		[ (thing at: 'read') value ] } do: [ :each | self shouldBeClosed: each ].
	component exports isEmpty ifTrue: [ self error: 'The exports of the component are gone' ].
	component printString.
	componentInstance printString.
	thing printString
]

{ #category : 'running' }
WasmRestartCheck >> verifyNew [

	self use: (self newInstanceOf: (WasmModule fromText: self moduleText)).
	self use: (self newInstanceOf: (WasmModule fromCompiledBytes: compiled engine: WasmEngine default)).
	self useComponent: (self newInstanceOfComponent: (WasmComponent fromText: self componentText)).
	self useComponent: (self newInstanceOfComponent: (WasmComponent fromCompiledBytes: compiledComponent engine: WasmEngine default))
]

{ #category : 'running' }
WasmRestartCheck >> verifyRunningCalls [
	"The calls of the last run end with an error, and nothing else happens."

	| limit |
	limit := DateAndTime now + 10 seconds.
	[ results size = processes size ] whileFalse: [
			DateAndTime now > limit ifTrue: [ self error: 'A call from before the restart did not end' ].
			50 milliSeconds wait ].
	results asSet asArray = #( WasmClosedError ) ifFalse: [
		self error: 'The calls from before the restart ended with ' , results asArray printString ]
]
