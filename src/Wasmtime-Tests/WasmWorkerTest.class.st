"
I test how a process gives work to a WasmWorker, and what an interruption changes. Example:

	WasmWorkerTest run: #testInterruptedProcessWaitsForTheEnd
"
Class {
	#name : 'WasmWorkerTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'worker'
	],
	#category : 'Wasmtime-Tests-Library',
	#package : 'Wasmtime-Tests',
	#tag : 'Library'
}

{ #category : 'running' }
WasmWorkerTest >> setUp [

	super setUp.
	worker := WasmWorker new
]

{ #category : 'tests' }
WasmWorkerTest >> testClientsTakeTurns [
	"They come in while the first task waits, and are served in this order."

	| gate log |
	gate := Semaphore new.
	log := OrderedCollection new.
	[ worker evaluate: [ gate wait ] ] forkAt: Processor activePriority + 1.
	1 to: 3 do: [ :index | [ worker evaluate: [ log add: index ] ] forkAt: Processor activePriority + 1 ].
	self assertEmpty: log.
	gate signal.
	worker evaluate: [ log add: 4 ].
	self assert: log asArray equals: #( 1 2 3 4 )
]

{ #category : 'tests' }
WasmWorkerTest >> testEndedWorkerProcess [

	(worker evaluate: [ Processor activeProcess ]) terminate.
	self assert: (worker evaluate: [ 7 ]) equals: 7
]

{ #category : 'tests' }
WasmWorkerTest >> testErrorIsSignalledInTheCaller [

	self should: [ worker evaluate: [ 1 / 0 ] ] raise: ZeroDivide.
	self assert: (worker evaluate: [ 7 ]) equals: 7
]

{ #category : 'tests' }
WasmWorkerTest >> testInterruptedAnywhere [
	"The process gets back its own priority, whatever was interrupted."

	| priority |
	priority := Processor activePriority.
	200 timesRepeat: [
			[ [ worker evaluate: [ ] ] repeat ] valueWithin: 1 milliSecond onTimeout: [ ].
			self assert: Processor activePriority equals: priority.
			self assert: (worker evaluate: [ 7 ]) equals: 7 ]
]

{ #category : 'tests' }
WasmWorkerTest >> testInterruptedProcessLeavesBeforeItsTurn [
	"It does not wait for the task of another process, and its own one is never done."

	| gate log waiting |
	gate := Semaphore new.
	log := OrderedCollection new.
	[ worker evaluate: [ gate wait ] ] forkAt: Processor activePriority + 1.
	waiting := [ worker evaluate: [ log add: #cancelled ] ] forkAt: Processor activePriority + 1.
	waiting terminate.
	self assert: waiting isTerminated.
	gate signal.
	worker evaluate: [ log add: #next ].
	self assert: log asArray equals: #( next )
]

{ #category : 'tests' }
WasmWorkerTest >> testInterruptedProcessWaitsForTheEnd [

	| isOver process |
	isOver := false.
	process := [
		           worker evaluate: [
				           50 milliSeconds wait.
				           isOver := true ] ] fork.
	10 milliSeconds wait.
	self deny: isOver.
	process terminate.
	self assert: isOver.
	self assert: (worker evaluate: [ 7 ]) equals: 7
]

{ #category : 'tests' }
WasmWorkerTest >> testMoreImportantProcessGoesFirst [
	"It became ready during the work, and does not wait until the first process waits itself."

	| isReady log |
	isReady := Semaphore new.
	log := OrderedCollection new.
	[
		isReady wait.
		log add: #important ] forkAt: Processor activePriority + 1.
	worker evaluate: [ isReady signal ].
	log add: #other.
	self assert: log asArray equals: #( important other )
]

{ #category : 'tests' }
WasmWorkerTest >> testOneProcessForAllClients [
	"The more important client comes in at any moment of the other one."

	| processes isOver end |
	processes := IdentitySet new.
	isOver := false.
	[
		[ isOver ] whileFalse: [
				1 milliSecond wait.
				worker evaluate: [ processes add: Processor activeProcess ] ] ] forkAt: Processor activePriority + 1.
	end := Time millisecondClockValue + 1000.
	[ Time millisecondClockValue < end ] whileTrue: [ worker evaluate: [ processes add: Processor activeProcess ] ].
	isOver := true.
	self assert: processes size equals: 1
]

{ #category : 'tests' }
WasmWorkerTest >> testOwnProcess [

	| process |
	process := worker evaluate: [ Processor activeProcess ].
	self deny: process identicalTo: Processor activeProcess.
	self assert: (worker evaluate: [ worker evaluate: [ Processor activeProcess ] ]) identicalTo: process
]

{ #category : 'tests' }
WasmWorkerTest >> testSecondProcessEnds [
	"Two clients can find out at the same time that there is no process."

	| process second |
	process := worker evaluate: [ Processor activeProcess ].
	second := [ worker workAlone ] forkAt: Processor activePriority + 1.
	self assert: second isTerminated.
	self assert: (worker evaluate: [ Processor activeProcess ]) identicalTo: process
]

{ #category : 'tests' }
WasmWorkerTest >> testSuspendedProcessStopsNobody [
	"A debugger or the process browser can suspend a process at any moment."

	| gate process answer |
	gate := Semaphore new.
	process := [
		           answer := worker evaluate: [
				                     gate wait.
				                     #first ] ] forkAt: Processor activePriority + 1.
	process suspend.
	gate signal.
	self assert: (worker evaluate: [ 7 ]) equals: 7.
	self assert: answer isNil.
	process resume.
	self assert: answer equals: #first
]

{ #category : 'tests' }
WasmWorkerTest >> testTimeoutWaitsForTheEnd [

	| isOver answer |
	isOver := false.
	answer := [
		          worker evaluate: [
				          50 milliSeconds wait.
				          isOver := true ] ] valueWithin: 10 milliSeconds onTimeout: [ isOver ].
	self deny: answer.
	self assert: isOver
]
