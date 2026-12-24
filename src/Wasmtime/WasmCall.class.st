"
I run something of a module, from its beginning to its end, for the process that asks for it. My subclasses say what: a function, or the start of an instance.

Wasmtime runs a module on a stack of its own, and gives it back to me in two cases:
- The module used a slice of its fuel. I look at the time, and let the other processes of Pharo work.
- The module calls a function of Pharo. I evaluate its block in the process of the caller, like any block. So an error, a non-local return and the end of the process do what they do everywhere in Pharo. They leave the block, and I drop what is left of the module's call.

While a module waits for a function of Pharo, that function can use the store again, and call the module again. Wasmtime must know all that runs in the store then, to look for its references. So I do this work from inside the waiting call: I note it in 'operation', and go on with the waiting call, which asks at once whether its function is done. There I do the work, and answer that it is not done. See #evaluate:.

All that touches C is done by the WasmWorker of the runtime, which nothing interrupts. The process of the caller can be interrupted anywhere. It then waits for the end of the slice, and drops the call.

I am made by WasmFunction and WasmInstance. Example:

	(WasmModule fromText: '(module (func (export ""one"") (result i32) i32.const 1))') instantiate at: 'one'

Instance variables:
- store: where the module lives
- parent: the call that waits for a function of Pharo, which made me, or nil
- future: the WasmFuture of C
- deadline: the time of the millisecond clock when I must be over, or nil
- outcome: the exception to signal at my end, or nil
- hostFunction: the WasmHostFunction that the module just called, or nil
- hostArguments: what the module gave to it
- hostResults: where its results go in C
- reply: a block that writes there what the function answered, or nil
- operation: a block to evaluate inside my waiting module, or nil
- failure: the error that happened in a call from C, or nil
- isHostDone: whether no function of Pharo is at work, so that the module can go on
"
Class {
	#name : 'WasmCall',
	#superclass : 'Object',
	#instVars : [
		'store',
		'parent',
		'future',
		'deadline',
		'outcome',
		'hostFunction',
		'hostArguments',
		'hostResults',
		'operation',
		'failure',
		'isHostDone',
		'reply',
		'isComplete'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'private' }
WasmCall >> advance [
	"Let the module run until it is over or calls a function of Pharo, and the other processes after each slice of fuel. Answer whether the call is over."

	^ [
		  [
			  self checkDeadline.
			  (self performOutside: [ self step ]) or: [ hostFunction isNotNil ] ] whileFalse: [ self pause ].
		  hostFunction isNil ]
		  on: Error
		  do: [ :error |
				  outcome := error.
				  true ]
]

{ #category : 'private' }
WasmCall >> checkDeadline [

	(deadline isNotNil and: [ Time millisecondClockValue > deadline ]) ifTrue: [
		WasmTimeLimitError signal: ('The call took more than its time limit of {1}.' format: { store timeLimit }) ]
]

{ #category : 'accessing' }
WasmCall >> deadline [

	^ deadline
]

{ #category : 'running' }
WasmCall >> evaluate: aBlock [
	"Evaluate a block that uses the store in C, while my module waits for a function of Pharo. I go on with my module, which asks me at once whether the function is done: see #resume. So Wasmtime sees the frames of my module while the block works, and finds the references in them."

	| answer |
	isHostDone ifTrue: [ self refuseOperation ].
	self performOutside: [
			operation := [ answer := aBlock value ].
			future poll.
			self signalFailure ].
	^ answer
]

{ #category : 'private' }
WasmCall >> finish [
	"Read what C left, while it is there."

	future takeFailure ifNil: [ self readResult ] ifNotNil: [ :native | outcome := self outcomeFor: native ]
]

{ #category : 'callbacks' }
WasmCall >> function: aHostFunction caller: aCaller arguments: arguments results: results [
	"My module calls a function of Pharo. I am called from C as well."

	hostFunction := aHostFunction.
	hostResults := results.
	isHostDone := false.
	[ hostArguments := aHostFunction readArgumentsAt: arguments caller: aCaller in: store ]
		on: Error
		do: [ :error | failure := error ]
]

{ #category : 'private' }
WasmCall >> futureClass [

	^ WasmFuture
]

{ #category : 'initialization' }
WasmCall >> initialize [

	super initialize.
	isHostDone := true.
	isComplete := false
]

{ #category : 'private' }
WasmCall >> isBroken [
	"Whether something ended me in the middle, or with an error of the module."

	^ isComplete not and: [ self isStarted ]
]

{ #category : 'testing' }
WasmCall >> isStarted [
	"Whether my module has begun. Before that, it got nothing of what the caller gives."

	^ future isNotNil and: [ future isStarted ]
]

{ #category : 'private' }
WasmCall >> newDeadline [
	"The functions of Pharo and what they call share the time of the outermost call."

	parent ifNotNil: [ ^ parent deadline ].
	^ store timeLimit ifNotNil: [ :limit | Time millisecondClockValue + limit asMilliSeconds ]
]

{ #category : 'private' }
WasmCall >> newFutureOfSize: aSize [
	"The memory for the call. The store knows it from now on, for the case that nobody ends the call."

	future := self futureClass on: store runtime size: aSize.
	store handle addFuture: future.
	^ future buffer
]

{ #category : 'accessing' }
WasmCall >> number [
	"How many calls I am inside of, and one for me."

	^ parent ifNil: [ 1 ] ifNotNil: [ parent number + 1 ]
]

{ #category : 'private' }
WasmCall >> outcomeFor: aFailure [
	"The exception for the end of the module, which is signalled later. An exception that the module threw waits in the store."

	^ store takeException ifNil: [ aFailure asErrorOr: WasmError ]
]

{ #category : 'accessing' }
WasmCall >> parent [
	"The call that waits for me, because its module called a function of Pharo that calls a module, or nil."

	^ parent
]

{ #category : 'private' }
WasmCall >> pause [
	"The turn of the other processes between two slices."

	Processor yield
]

{ #category : 'private' }
WasmCall >> performOutside: aBlock [
	"What runs beside my module is done inside the call that waits for me, when there is one. In both cases it is done by the WasmWorker."

	store handle address.
	^ parent ifNil: [ store runtime critical: aBlock ] ifNotNil: [ parent evaluate: aBlock ]
]

{ #category : 'private' }
WasmCall >> prepare [
	"Do in the process of the caller what can be done there before the beginning. A subclass that has nothing to do starts at once."

	
]

{ #category : 'private' }
WasmCall >> readAnswer [
	"Read in the process of the caller what can be read there after the end, while the memory of the call exists."

	
]

{ #category : 'private' }
WasmCall >> readResult [

	self subclassResponsibility
]

{ #category : 'private' }
WasmCall >> refuseOperation [
	"Something interrupted my process, and its handler works on top of my call. Wasmtime can do nothing else in this store before the call is over or dropped."

	WasmError signal:
		'This store is in the middle of a call, which was interrupted. Leave the call first: use the store after the handler or the block of the timeout, not inside.'
]

{ #category : 'releasing' }
WasmCall >> release [
	"Drop what is left of my call. The worker does it as a whole. I ask again when something interrupts me before that, or the store would never be free again."

	[
		store runtime critical: [
				| isBroken |
				isBroken := self isBroken.
				future ifNotNil: [ store handle releaseFuture: future ].
				store currentCall: parent.
				isBroken ifTrue: [ store breakComponents ] ] ] ifCurtailed: [ self release ]
]

{ #category : 'private' }
WasmCall >> result [

	^ self subclassResponsibility
]

{ #category : 'callbacks' }
WasmCall >> resume [
	"My module asks whether the function of Pharo is done. I am called from C, in a process of its own, and must not signal an error here."

	| block |
	operation ifNil: [ ^ false ].
	block := operation.
	operation := nil.
	block
		on: Error
		do: [ :error |
				failure := error.
				^ false ].
	^ isHostDone
]

{ #category : 'running' }
WasmCall >> run [
	"Answer what the call gives, or signal what went wrong. When an error, a non-local return or the end of the process leaves a function of Pharo, what is left of the call is dropped here. My own errors are signalled after that, so their handlers can use the store."

	^ store critical: [
			  parent := store currentCall.
			  [
				  store currentCall: self.
				  deadline := self newDeadline.
				  self prepare.
				  [ outcome isNotNil or: [ self advance ] ] whileFalse: [ self runHostFunction ].
				  outcome ifNil: [ self readAnswer ].
				  isComplete := outcome isNil.
				  self release ] ifCurtailed: [ self release ].
			  outcome ifNotNil: [ outcome signal ].
			  self result ]
]

{ #category : 'private' }
WasmCall >> runHostFunction [
	"I am called again by the module when it calls another function, so I forget this one first. A module that calls one function after the other uses little fuel, so the other processes get their turn here as well."

	| function arguments value |
	function := hostFunction.
	arguments := hostArguments.
	hostFunction := hostArguments := nil.
	value := function valueWithArguments: arguments.
	reply := [
		         function writeResult: value to: hostResults in: store.
		         isHostDone := true ].
	Processor yield
]

{ #category : 'private' }
WasmCall >> signalFailure [
	"An error that was caught in the process of a callback goes on in mine."

	| error |
	error := failure ifNil: [ ^ self ].
	failure := nil.
	error signal
]

{ #category : 'private' }
WasmCall >> start [
	"Make the future."

	self subclassResponsibility
]

{ #category : 'private' }
WasmCall >> step [
	"Let the module run for a slice, first with the answer of the function that it called. Answer whether it is over."

	self isStarted ifFalse: [ self start ].
	operation := reply.
	reply := nil.
	future poll ifFalse: [
			self signalFailure.
			^ false ].
	self finish.
	^ true
]

{ #category : 'initialization' }
WasmCall >> store: aStore [

	store := aStore
]

{ #category : 'running' }
WasmCall >> waitUntil: aNumber [
	"Let the other processes of Pharo work until the clock shows this number of milliseconds, or my time is over."

	| now |
	[
		self checkDeadline.
		now := Time millisecondClockValue.
		now < aNumber ] whileTrue: [
			| rest |
			rest := aNumber - now min: 60000.
			deadline ifNotNil: [ rest := rest min: deadline - now + 1 ].
			(Delay forMilliseconds: rest) wait ]
]
