"
I run the code of C that can call Pharo, in a process of my own that nobody else knows.

While C waits for an answer of Pharo, the process that called C is only suspended, and any other process can end it, or signal an exception in it. This one would then go on in Pharo with the frames of C still below it, and the VM would crash. So a process never calls such code itself. It gives me a block, and waits for its end. It can be interrupted while it waits, but it leaves only when C is done.

I do one block at a time, because the calls from C to Pharo must end in the reverse order of their beginning.

The two processes hand over to each other as if there was one. For this the other one, my client, has my priority at two moments: when it gives me a task, until it waits, and when it goes on.
- Otherwise it would lose its turn to the processes of its own priority, with each short call.
- When C calls Pharo while some process is ready to run, the VM runs this one first, and sees the call from C only at its next heartbeat, a millisecond later.
While my client waits, it has its own priority. So what interrupts it runs with this one.

Example:

	WasmWorker new evaluate: [ 3 + 4 ] ""7""

Instance variables:
- lock: held by the process that I work for
- process: where I work
- task: the block to evaluate, or nil when I am free
- hasTask: the semaphore that tells my process about a task
- isFree: the semaphore that tells the other process about its end
- client: the process that gave me the task
- clientPriority: its own priority
- prioritySlot: where a process has its priority. Process>>#priority: makes the process yield, and takes longer than a call
"
Class {
	#name : 'WasmWorker',
	#superclass : 'Object',
	#instVars : [
		'process',
		'task',
		'hasTask',
		'isFree',
		'client',
		'clientPriority',
		'prioritySlot',
		'isClientRaised',
		'lock'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'private' }
WasmWorker >> ensureProcess [
	"It runs at once, so I must know it before."

	(process isNil or: [ process isTerminated ]) ifFalse: [ ^ self ].
	process := [ [ self work ] repeat ] newProcess.
	process
		name: 'Wasmtime';
		priority: self priority;
		resume
]

{ #category : 'evaluating' }
WasmWorker >> evaluate: aBlock [
	"Answer what the block answers. An error in it is signalled in the process that sent me this message. A block that I evaluate can use me again."

	| answer failure |
	Processor activeProcess == process ifTrue: [ ^ aBlock value ].
	lock critical: [
			self run: [
					[ answer := aBlock value ]
						on: Error
						do: [ :error | failure := error ] ] ].
	failure ifNotNil: [ failure signal ].
	^ answer
]

{ #category : 'private' }
WasmWorker >> handOver [
	"Let my process work, and wait for it. To signal once too often does no harm."

	self ensureProcess.
	client := Processor activeProcess.
	[
		self raiseClient.
		hasTask signal.
		isFree wait ] ensure: [ self lowerClient ].
	self letOthersGoFirst
]

{ #category : 'initialization' }
WasmWorker >> initialize [

	super initialize.
	lock := WasmLock new.
	hasTask := Semaphore new.
	isFree := Semaphore new.
	isClientRaised := false.
	prioritySlot := Process slotNamed: #priority
]

{ #category : 'private' }
WasmWorker >> letOthersGoFirst [
	"A process that is more important than my client may have become ready while I worked. The VM looks for it only when a process waits, so mine wakes up and waits again."

	self priority - 1 to: clientPriority + 1 by: -1 do: [ :each |
	(Processor waitingProcessesAt: each) isEmpty ifFalse: [ ^ hasTask signal ] ]
]

{ #category : 'private' }
WasmWorker >> lowerClient [
	"The last line comes last, for the case that something interrupts me before."

	isClientRaised ifFalse: [ ^ self ].
	prioritySlot write: clientPriority to: client.
	isClientRaised := false
]

{ #category : 'accessing' }
WasmWorker >> priority [
	"The one that Pharo gives to the calls from C."

	^ Processor highIOPriority - 1
]

{ #category : 'private' }
WasmWorker >> raiseClient [
	"I remember the priority each time: who ends a process changes it. A client that was interrupted waits for the same task again, and is raised already."

	isClientRaised ifTrue: [ ^ self ].
	clientPriority := client priority.
	isClientRaised := true.
	prioritySlot write: (clientPriority max: self priority) to: client
]

{ #category : 'private' }
WasmWorker >> run: aBlock [
	"The first line matters when an exception interrupted the active process here, and its handler comes back."

	self waitForEnd.
	[
		task := aBlock.
		self waitForEnd ] ifCurtailed: [ self waitForEnd ]
]

{ #category : 'private' }
WasmWorker >> waitForEnd [
	"Whatever interrupts this, it is left only when my process is free. The first line matters when an exception kept #handOver from its last one."

	self lowerClient.
	[ task isNil ] whileFalse: [ [ self handOver ] ifCurtailed: [ self waitForEnd ] ]
]

{ #category : 'private' }
WasmWorker >> work [
	"My client is not there when something interrupted it."

	hasTask wait.
	task ifNil: [ ^ self ].
	self lowerClient.
	task ensure: [
			task := nil.
			isFree isEmpty ifFalse: [ self raiseClient ].
			isFree signal ]
]
