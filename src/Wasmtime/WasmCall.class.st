"
I run something of a module, from its beginning to its end, in the process that asks for it. My subclasses say what: a function, or the start of an instance.

Wasmtime runs a module on a stack of its own, and gives it back to me in two cases:
- The module used a slice of its fuel. I look at the time, and let the other processes of Pharo work.
- The module calls a function of Pharo. I evaluate its block in the process of the caller, like any block. So an error, a non-local return and the end of the process do what they do everywhere in Pharo. They leave the block, and I drop what is left of the module's call.

While a module waits for a function of Pharo, that function can use the store again, and call the module again. Wasmtime must know all that runs in the store then, to look for its references. So I do this work from inside the waiting call: I note it in 'operation', and go on with the waiting call, which asks at once whether its function is done. There I do the work, and answer that it is not done. See #evaluate:.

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
- operation: a block to evaluate inside my waiting module, or nil
- answer: what this block answered
- failure: the exception that this block signalled, or nil
- isHostDone: whether the results of the function are ready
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
		'answer',
		'failure',
		'isHostDone'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'private' }
WasmCall >> advance [
	"Let the module run until it is over, needs something, or has used its slice of fuel. Answer whether it is over."

	| isOver |
	isOver := self performOutside: [ self step ].
	self signalFailure.
	^ isOver
]

{ #category : 'private' }
WasmCall >> attend [
	"My module waits. Nothing of C runs now, so everything is allowed."

	hostFunction ifNil: [ Processor yield ] ifNotNil: [ self runHostFunction ].
	self checkDeadline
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

	operation := aBlock.
	answer := nil.
	self performOutside: [ future poll ].
	self signalFailure.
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

{ #category : 'initialization' }
WasmCall >> initialize [

	super initialize.
	isHostDone := false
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

	future := WasmFuture on: store runtime size: aSize.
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
WasmCall >> performOutside: aBlock [
	"What runs beside my module is done inside the call that waits for me, when there is one."

	store handle address.
	^ parent ifNil: [ store runtime critical: aBlock ] ifNotNil: [ parent evaluate: aBlock ]
]

{ #category : 'private' }
WasmCall >> readResult [

	self subclassResponsibility
]

{ #category : 'releasing' }
WasmCall >> release [

	store currentCall: parent.
	future ifNil: [ ^ self ].
	store handle removeFuture: future.
	store runtime critical: [ future release ]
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
	[ answer := block value ]
		on: Error
		do: [ :error |
				failure := error.
				^ false ].
	^ isHostDone
]

{ #category : 'running' }
WasmCall >> run [
	"Answer what the call gives, or signal what went wrong. When an error, a non-local return or the end of the process leaves a function of Pharo, what is left of the call is dropped here."

	^ store critical: [
			  parent := store currentCall.
			  store currentCall: self.
			  [
				  deadline := self newDeadline.
				  [ self advance ] whileFalse: [ self attend ] ] ensure: [ self release ].
			  outcome ifNotNil: [ outcome signal ].
			  self result ]
]

{ #category : 'private' }
WasmCall >> runHostFunction [
	"I am called again by the module when it calls another function, so I forget this one first."

	| function arguments value |
	function := hostFunction.
	arguments := hostArguments.
	hostFunction := hostArguments := nil.
	value := function valueWithArguments: arguments.
	isHostDone := true.
	operation := [ function writeResult: value to: hostResults in: store ]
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

	future ifNil: [ self start ].
	future poll ifFalse: [ ^ false ].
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
