"
I test that one process at a time is in a WasmLock, and that an interruption never leaves it locked. Example:

	WasmLockTest run: #testInterruptedAnywhere
"
Class {
	#name : 'WasmLockTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'lock'
	],
	#category : 'Wasmtime-Tests-Library',
	#package : 'Wasmtime-Tests',
	#tag : 'Library'
}

{ #category : 'asserting' }
WasmLockTest >> assertFree [
	"Another process can come in at once."

	| answer |
	answer := #none.
	[ answer := lock critical: [ #in ] ifBusy: [ #busy ] ] forkAt: Processor activePriority + 1.
	self assert: answer equals: #in
]

{ #category : 'running' }
WasmLockTest >> setUp [

	super setUp.
	lock := WasmLock new
]

{ #category : 'tests' }
WasmLockTest >> testBusy [

	| answer |
	lock critical: [
			self assert: (lock critical: [ #in ] ifBusy: [ #busy ]) equals: #in.
			[ answer := lock critical: [ #in ] ifBusy: [ #busy ] ] forkAt: Processor activePriority + 1 ].
	self assert: answer equals: #busy
]

{ #category : 'tests' }
WasmLockTest >> testErrorFreesTheLock [

	self should: [ lock critical: [ 1 / 0 ] ] raise: ZeroDivide.
	self assertFree
]

{ #category : 'tests' }
WasmLockTest >> testInterruptedAnywhere [

	100 timesRepeat: [
			[ [ lock critical: [ lock critical: [ ] ] ] repeat ] valueWithin: 1 milliSecond onTimeout: [ ].
			self assertFree ]
]

{ #category : 'tests' }
WasmLockTest >> testProcessesTakeTurns [
	"The first one comes back at once each time, and the other one gets in all the same."

	| isOver rounds |
	isOver := false.
	rounds := 0.
	[ lock critical: [ isOver := true ] ] fork.
	[ isOver or: [ rounds = 1000 ] ] whileFalse: [
			lock critical: [ Processor yield ].
			rounds := rounds + 1 ].
	self assert: isOver
]

{ #category : 'tests' }
WasmLockTest >> testSameProcessComesInAgain [

	self assert: (lock critical: [ lock critical: [ 7 ] ]) equals: 7.
	self assertFree
]

{ #category : 'tests' }
WasmLockTest >> testWaitingProcessIsTerminated [
	"The next one that waits still gets its turn."

	| first second log |
	log := OrderedCollection new.
	lock critical: [
			first := [ lock critical: [ log add: #first ] ] forkAt: Processor activePriority + 1.
			second := [ lock critical: [ log add: #second ] ] forkAt: Processor activePriority + 1.
			first terminate ].
	self assert: log asArray equals: #( second ).
	self assert: second isTerminated.
	self assertFree
]
