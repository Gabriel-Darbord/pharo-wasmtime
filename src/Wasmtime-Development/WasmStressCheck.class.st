"
I let modules trap many times, in each way of WasmSurvivalCheck, while the image does what images do: errors of Pharo go through the modules, the garbage collector runs, sockets send and receive, and timers tick. The image must go on, and each call must end with the trap that it deserves.

Example, small:

	WasmStressCheck new run: 1000

Instance variables:
- calls: a Bag of what ended the calls
- ticks: how often the timer came back
- exchanges: how many messages went through the sockets and came back unchanged
- collections: how often the garbage collector ran because of me
- problems: a text for each thing that went wrong
- isRunning: false when the other processes must end
- listener: the socket that waits for the client
- processes: the process of the timer and those of the sockets
- exit: a block that returns from the method that called the module
"
Class {
	#name : 'WasmStressCheck',
	#superclass : 'Object',
	#instVars : [
		'calls',
		'ticks',
		'exchanges',
		'collections',
		'problems',
		'isRunning',
		'listener',
		'processes',
		'exit'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'processes' }
WasmStressCheck >> address [
	"This computer."

	^ #[ 127 0 0 1 ]
]

{ #category : 'processes' }
WasmStressCheck >> answerMessages [
	"The server sends back what it gets."

	| stream |
	stream := SocketStream on: (listener waitForAcceptFor: 10).
	[
		stream binary.
		[ isRunning ] whileTrue: [
				stream
					nextPutAll: (stream next: 1000);
					flush ] ] ensure: [ stream close ]
]

{ #category : 'running' }
WasmStressCheck >> call: aFunction expecting: aCode [

	| code |
	code := [
		        aFunction value.
		        #nothing ]
		        on: WasmTrap
		        do: [ :trap | trap code ].
	self note: code expecting: aCode
]

{ #category : 'accessing' }
WasmStressCheck >> calls [

	^ calls
]

{ #category : 'processes' }
WasmStressCheck >> fork: aBlock [
	"An error of these processes is a problem to report, not one to debug."

	processes add: ([
			 aBlock
				 on: Error
				 do: [ :error | isRunning ifTrue: [ problems add: error description ] ] ] forkAt: Processor userInterruptPriority)
]

{ #category : 'initialization' }
WasmStressCheck >> initialize [

	super initialize.
	calls := Bag new.
	problems := OrderedCollection new.
	processes := OrderedCollection new.
	ticks := exchanges := collections := 0.
	isRunning := false
]

{ #category : 'running' }
WasmStressCheck >> leave: anInstance [
	"The function of Pharo returns from this method, past the module that waits for it."

	exit := [ ^ #left ].
	(anInstance at: 'leave') value.
	^ #nothing
]

{ #category : 'accessing' }
WasmStressCheck >> moduleText [
	"What ends a call besides a trap of the module itself."

	^ '(module
	(import "pharo" "fail" (func $fail))
	(import "pharo" "again" (func $again))
	(import "pharo" "inside" (func $inside))
	(import "pharo" "leave" (func $leave))
	(memory 1)
	(tag $wrong (param i32))
	(func (export "fail") (call $fail))
	(func (export "again") (call $again))
	(func (export "inside") (call $inside))
	(func (export "turn") (loop (br 0)))
	(func (export "leave") (call $leave))
	(func (export "throw") (throw $wrong (i32.const 7)))
	(func (export "trap") (drop (i32.load (i32.const -4)))))'
]

{ #category : 'private' }
WasmStressCheck >> newInstance [
	"The function named again calls the same module, which traps below it. The one named inside calls it as well, and never ends."

	| instance |
	instance := (WasmModule fromText: self moduleText) instantiateWith: [ :imports |
			            imports
				            at: 'pharo' at: 'fail' do: [ 1 / 0 ];
				            at: 'pharo' at: 'again' do: [ (instance at: 'trap') value ];
				            at: 'pharo' at: 'inside' do: [ (instance at: 'turn') value ];
				            at: 'pharo' at: 'leave' do: [ exit value ] ].
	^ instance
]

{ #category : 'running' }
WasmStressCheck >> note: aCode expecting: anotherCode [

	calls add: aCode.
	aCode = anotherCode ifFalse: [
			problems add: ('expected {1}, got {2}' format: {
						 anotherCode.
						 aCode }) ]
]

{ #category : 'accessing' }
WasmStressCheck >> problems [

	^ problems
]

{ #category : 'accessing' }
WasmStressCheck >> report [

	^ String streamContents: [ :stream |
			  stream
				  <<
					  ('{1} calls, {2} of them with a trap, {3} garbage collections, {4} messages through sockets, {5} ticks of a timer, {6} problems'
						   format: {
								   calls size.
								   self trapCount.
								   collections.
								   exchanges.
								   ticks.
								   problems size });
				  lf.
			  calls asSet sorted do: [ :each |
					  stream
						  << ('  {1}: {2}' format: {
										   each.
										   (calls occurrencesOf: each) });
						  lf ].
			  problems asSet do: [ :each |
					  stream
						  << each;
						  lf ] ]
]

{ #category : 'running' }
WasmStressCheck >> run [
	"Signal an error when something went wrong."

	self run: 100000.
	(problems isEmpty and: [ ticks > 100 and: [ exchanges > 100 ] ]) ifFalse: [ self error: self report ].
	^ self report
]

{ #category : 'running' }
WasmStressCheck >> run: aCount [
	"Make at least this number of calls that trap."

	self startProcesses.
	[ [ self trapCount < aCount ] whileTrue: [ self runRound ] ] ensure: [ self stopProcesses ]
]

{ #category : 'running' }
WasmStressCheck >> runOthers: anInstance [

	self
		note: ([ (anInstance at: 'fail') value ]
				 on: ZeroDivide
				 do: [ :error | #errorOfPharo ])
		expecting: #errorOfPharo.
	self
		note: ([ (anInstance at: 'again') value ]
				 on: WasmTrap
				 do: [ :trap | trap code ])
		expecting: #memoryOutOfBounds.
	self note: (self leave: anInstance) expecting: #left.
	self note: ([ (anInstance at: 'inside') value ] valueWithin: 1 milliSecond onTimeout: [ #interrupted ]) expecting: #interrupted.
	self
		note: ([ (anInstance at: 'throw') value ]
				 on: WasmUncaughtException
				 do: [ :error | #exceptionOfModule ])
		expecting: #exceptionOfModule
]

{ #category : 'running' }
WasmStressCheck >> runRound [
	"New instances, then each way to trap ten times."

	| survival others |
	survival := (WasmModule fromText: WasmSurvivalCheck new moduleText) instantiate.
	others := self newInstance.
	10 timesRepeat: [
			survival names do: [ :name | self call: (survival at: name) expecting: (WasmSurvivalCheck new codeOf: name) ].
			self runOthers: others.
			self runStart.
			Smalltalk garbageCollectMost ].
	Smalltalk garbageCollect.
	collections := collections + 11
]

{ #category : 'running' }
WasmStressCheck >> runStart [
	"A module that traps before it is there."

	self
		note: ([
				 (WasmModule fromText: '(module (func $start unreachable) (start $start))') instantiate.
				 #nothing ]
				 on: WasmTrap
				 do: [ :trap | trap code ])
		expecting: #unreachable
]

{ #category : 'processes' }
WasmStressCheck >> sendMessages [

	| stream message |
	stream := SocketStream openConnectionToHost: self address port: listener localPort.
	[
		stream binary.
		[ isRunning ] whileTrue: [
				message := (1 to: 1000) collect: [ :index | exchanges + index \\ 251 ] as: ByteArray.
				stream
					nextPutAll: message;
					flush.
				(stream next: 1000) = message ifFalse: [ problems add: 'a message came back changed' ].
				exchanges := exchanges + 1.
				1 milliSecond wait ] ] ensure: [ stream close ]
]

{ #category : 'processes' }
WasmStressCheck >> startProcesses [

	isRunning := true.
	listener := Socket newTCP.
	listener listenOn: 0 backlogSize: 8 interface: self address.
	self
		fork: [ self tick ];
		fork: [ self answerMessages ];
		fork: [ self sendMessages ]
]

{ #category : 'processes' }
WasmStressCheck >> stopProcesses [

	isRunning := false.
	100 milliSeconds wait.
	processes do: [ :each | each terminate ].
	processes removeAll.
	listener destroy
]

{ #category : 'processes' }
WasmStressCheck >> tick [

	[ isRunning ] whileTrue: [
			1 milliSecond wait.
			ticks := ticks + 1 ]
]

{ #category : 'accessing' }
WasmStressCheck >> trapCount [
	"The other calls ended with an error of Pharo, a non-local return, an interruption, or an exception of the module."

	^ calls count: [ :each | (#( errorOfPharo left interrupted exceptionOfModule ) includes: each) not ]
]
