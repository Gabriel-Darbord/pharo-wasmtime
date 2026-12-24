"
I run the code of C that can call Pharo, in a process of my own that nobody else knows.

While C waits for an answer of Pharo, the process that called C is only suspended, and any other process can end it, or signal an exception in it. This one would then go on in Pharo with the frames of C still below it, and the VM would crash. So a process never calls such code itself. It gives me a block, as a WasmTask, and waits for its end. It can be interrupted while it waits, but it leaves only when C is done, or when I did not begin.

I do one task after the other, because the calls from C to Pharo must end in the reverse order of their beginning. The tasks belong to me, and no process holds anything that another one needs. So a process that a debugger suspends in the middle does not stop the others.

The two processes hand over to each other as if there was one. For this the other one, my client, has my priority at two moments: when it gives me a task, until it waits, and when it goes on.
- Otherwise it would lose its turn to the processes of its own priority, with each short call.
- When C calls Pharo while some process is ready to run, the VM runs this one first, and sees the call from C only at its next heartbeat, a millisecond later.
While my client waits, it has its own priority. So what interrupts it runs with this one.

Example:

	WasmWorker new evaluate: [ 3 + 4 ] ""7""

Instance variables:
- process: where I work, or nil before the first task and when something ended it
- tasks: an array of the tasks that I did not take yet. It is replaced, never changed
- hasTask: the semaphore that tells my process about a task
- isBusy: whether a task is at work
- prioritySlot: where a process has its priority. Process>>#priority: makes the process yield, and takes longer than a call
"
Class {
	#name : 'WasmWorker',
	#superclass : 'Object',
	#instVars : [
		'process',
		'hasTask',
		'prioritySlot',
		'tasks',
		'isBusy'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'private' }
WasmWorker >> add: aTask [
	"Several processes can add at the same time, and nothing locks them out. Nothing can come between the test with == and the assignment after it. When another process was faster, I try again."

	| before after |
	[
		before := tasks.
		after := before copyWith: aTask.
		before == tasks ifTrue: [
				tasks := after.
				^ self ] ] repeat
]

{ #category : 'private' }
WasmWorker >> ensureProcess [
	"I never ask a process whether it is terminated: while it runs, it can seem so to a client that is interrupted by it in the middle of the question. See #workAlone."

	process ifNil: [ [ self workAlone ] forkAt: self priority named: 'Wasmtime' ]
]

{ #category : 'evaluating' }
WasmWorker >> evaluate: aBlock [
	"Answer what the block answers. An error in it is signalled in the process that sent me this message. A block that I evaluate can use me again."

	| task |
	Processor activeProcess == process ifTrue: [ ^ aBlock value ].
	self ensureProcess.
	task := WasmTask block: aBlock for: Processor activeProcess.
	[
		self add: task.
		self waitFor: task ] ifCurtailed: [ self leave: task ].
	self letOthersGoFirst.
	^ task result
]

{ #category : 'private' }
WasmWorker >> evaluateTask: aTask [
	"The client gets my priority before it can go on, and never after that: it would keep it."

	aTask begin ifFalse: [ ^ self ].
	isBusy := true.
	self lowerClientOf: aTask.
	[ aTask evaluate ] ensure: [
			isBusy := false.
			aTask isAwaited ifTrue: [ self raiseClientOf: aTask ].
			aTask end ]
]

{ #category : 'initialization' }
WasmWorker >> initialize [

	super initialize.
	tasks := #(  ).
	hasTask := Semaphore new.
	isBusy := false.
	prioritySlot := Process slotNamed: #priority
]

{ #category : 'private' }
WasmWorker >> leave: aTask [
	"Something interrupted the client. A task that I did not begin is dropped at once, whatever the other clients do."

	self lowerClientOf: aTask.
	aTask cancel ifFalse: [ self waitFor: aTask ]
]

{ #category : 'private' }
WasmWorker >> letOthersGoFirst [
	"A process that is more important than my client may have become ready while I worked. The VM looks for it only when a process waits, so mine wakes up and waits again."

	self priority - 1 to: Processor activePriority + 1 by: -1 do: [ :each |
	(Processor waitingProcessesAt: each) isEmpty ifFalse: [ ^ hasTask signal ] ]
]

{ #category : 'private' }
WasmWorker >> lowerClientOf: aTask [
	"Who ends a process changes its priority. Then it is no longer mine, and stays."

	(aTask clientPriority isNotNil and: [ aTask client priority = self priority ]) ifTrue: [
		prioritySlot write: aTask clientPriority to: aTask client ]
]

{ #category : 'private' }
WasmWorker >> nextTask [
	"The one that waits longest, or nil. See #add:."

	| before after |
	[
		before := tasks.
		before isEmpty ifTrue: [ ^ nil ].
		after := before allButFirst.
		before == tasks ifTrue: [
				tasks := after.
				^ before first ] ] repeat
]

{ #category : 'accessing' }
WasmWorker >> priority [
	"The one that Pharo gives to the calls from C."

	^ Processor highIOPriority - 1
]

{ #category : 'private' }
WasmWorker >> raiseClientOf: aTask [

	| priority |
	priority := aTask client priority.
	priority < self priority ifFalse: [ ^ self ].
	aTask clientPriority: priority.
	prioritySlot write: self priority to: aTask client
]

{ #category : 'private' }
WasmWorker >> waitFor: aTask [
	"Whatever interrupts the client, it goes on only when I am done with the task. To signal once too often does no harm. When I am busy, the client waits longer, and must do it with its own priority."

	[
		[ aTask isOver ] whileFalse: [
				isBusy ifFalse: [ self raiseClientOf: aTask ].
				hasTask signal.
				aTask wait ].
		self lowerClientOf: aTask ] ifCurtailed: [ self leave: aTask ]
]

{ #category : 'private' }
WasmWorker >> work [

	| task |
	hasTask wait.
	[ (task := self nextTask) isNil ] whileFalse: [ self evaluateTask: task ]
]

{ #category : 'private' }
WasmWorker >> workAlone [
	"The process takes its place itself, and gives it back when something ends it. Two clients can start one at the same time. Then the second one finds the place taken, and ends."

	| active |
	active := Processor activeProcess.
	[
		process == nil ifTrue: [ process := active ].
		[ process == active ] whileTrue: [ self work ] ] ensure: [ process == active ifTrue: [ process := nil ] ]
]
