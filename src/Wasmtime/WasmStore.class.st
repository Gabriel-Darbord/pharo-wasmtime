"
I hold instances of modules with their memories, and the limits that they share. What belongs to two stores never meets.

Example:

	| store module instance |
	store := WasmStore new
		memoryLimit: 16 * 1024 * 1024;
		timeLimit: 100 milliSeconds;
		yourself.
	module := WasmModule fromText: '(module (func (export ""turn"") (loop br 0)))'.
	instance := module instantiateIn: store.
	[ (instance at: 'turn') value ] on: WasmTimeLimitError do: [ :error | error messageText ]

One process at a time uses me: another one waits until the first call is over. This holds as well when the first call waits in a function of Pharo. So such a function must not wait for another process that uses me.

My memory of C is freed when I and all that I hold are garbage collected, or with #close.

Instance variables:
- engine: the WasmEngine of my modules
- handle: the wasmtime_store_t of C
- number: what C knows me by
- lock: held by the process that uses me
- currentCall: the innermost WasmCall, or nil when nothing runs
- hostFunctions: the WasmHostFunction that my modules can call
- objects: the objects of Pharo that my modules hold, each at the index that C knows it by
- freeObjects: the indexes of objects that are free again
- limits: the largest size of a memory and of a table, and how many instances, tables and memories there can be
- timeLimit: the Duration of a call, or nil
- fuelLimit: whether #fuel: was sent
- programRun: the WasmProgramRun of the WASI program that I run, or nil
- components: the WasmStoreComponents, which knows what my components have
"
Class {
	#name : 'WasmStore',
	#superclass : 'Object',
	#instVars : [
		'engine',
		'handle',
		'number',
		'currentCall',
		'hostFunctions',
		'objects',
		'freeObjects',
		'limits',
		'timeLimit',
		'fuelLimit',
		'programRun',
		'lock',
		'components'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmStore class >> new [

	^ self on: WasmEngine default
]

{ #category : 'instance creation' }
WasmStore class >> on: anEngine [

	^ self basicNew
		  initialize;
		  engine: anEngine;
		  yourself
]

{ #category : 'functions' }
WasmStore >> addHostFunction: aHostFunction [
	"Answer the ticket for C. The function stays as long as I do, because my modules can keep it in a table."

	hostFunctions addLast: aHostFunction.
	^ self runtime ticketFor: hostFunctions size in: number
]

{ #category : 'private' }
WasmStore >> applyLimits [

	self evaluate: [ self library call: #wasmtime_store_limiter with: { handle address } , limits ]
]

{ #category : 'programs' }
WasmStore >> beginProgram: aProgramRun with: aNativeConfiguration [
	"Wasmtime keeps one WASI program for a store: its folders, its input. It takes the wasi_config_t. The functions of WASI that stay in Wasmtime, like the clocks, count as one instruction and take longer, so the other processes get their turn earlier."

	programRun := aProgramRun.
	self evaluate: [
			self library check: #wasmtime_context_set_wasi with: {
					self context.
					aNativeConfiguration } ].
	engine configuration isMetered ifTrue: [ self sliceSize: 100000 ]
]

{ #category : 'components' }
WasmStore >> breakComponents [
	"A call ended in the middle. Wasmtime lets no component of this store run again. An instance of a module can go on."

	components ifNotNil: [ components break ]
]

{ #category : 'running' }
WasmStore >> callAt: aNumber [
	"The call that waits, by its number. The outermost one has the number 1."

	| call |
	call := currentCall.
	[ call number = aNumber ] whileFalse: [ call := call parent ].
	^ call
]

{ #category : 'programs' }
WasmStore >> checkHasNoProgram [

	programRun ifNotNil: [ WasmError signal: 'This store has a WASI program already. Another one needs a store of its own.' ]
]

{ #category : 'private' }
WasmStore >> checkIsMetered [

	engine configuration isMetered ifFalse: [
		WasmError signal: 'The engine of this store does not count what its modules execute: it can have no limit of time or fuel.' ]
]

{ #category : 'releasing' }
WasmStore >> close [
	"Free my memory of C now, with all my instances. It signals an error while one of them runs."

	self critical: [
			currentCall ifNotNil: [ WasmError signal: 'This store cannot be closed while one of its modules runs.' ].
			handle release.
			programRun ifNotNil: [ programRun close ].
			components ifNotNil: [
					components
						break;
						dropObjects ] ]
]

{ #category : 'references' }
WasmStore >> collectGarbage [
	"Let Wasmtime free the objects that my modules do not reach any more, and forget those of Pharo that they held."

	self evaluate: [ self collectNativeGarbage ]
]

{ #category : 'private' }
WasmStore >> collectNativeGarbage [

	self library check: #wasmtime_context_gc with: { self context }
]

{ #category : 'components' }
WasmStore >> components [
	"What I remember about the components that live here."

	^ components ifNil: [ components := WasmStoreComponents new ]
]

{ #category : 'accessing' }
WasmStore >> context [
	"The wasmtime_context_t of C, or a WasmClosedError when it is gone."

	^ self library call: #wasmtime_store_context with: { handle address }
]

{ #category : 'running' }
WasmStore >> critical: aBlock [
	"One process at a time, which can come back here."

	^ lock critical: aBlock
]

{ #category : 'running' }
WasmStore >> currentCall [

	^ currentCall
]

{ #category : 'running' }
WasmStore >> currentCall: aCallOrNil [

	currentCall := aCallOrNil
]

{ #category : 'accessing' }
WasmStore >> engine [

	^ engine
]

{ #category : 'initialization' }
WasmStore >> engine: anEngine [

	engine := anEngine.
	number := self runtime register: self.
	handle := self runtime
		          keep: WasmStoreHandle new
		          at: (self library call: #wasmtime_store_new with: {
					           engine address.
					           ExternalAddress null.
					           ExternalAddress null })
		          releasedBy: #wasmtime_store_delete
		          named: 'store'
		          for: self.
	self applyLimits.
	engine configuration isMetered ifTrue: [
			self setFuel: 2 ** 64 - 1.
			self sliceSize: 10000000 ]
]

{ #category : 'running' }
WasmStore >> evaluate: aBlock [
	"Evaluate a block that works on the store in C. When a module waits for a function of Pharo, this is done from inside its call: see WasmCall."

	^ self critical: [
			  handle address.
			  currentCall ifNil: [ self runtime critical: aBlock ] ifNotNil: [ currentCall evaluate: aBlock ] ]
]

{ #category : 'evaluating' }
WasmStore >> evaluate: aBlock ifBusy: anotherBlock [
	"Evaluate the first block when I am open and no other process uses me, else the second one. A tool that must not wait asks me so."

	self isOpen ifFalse: [ ^ anotherBlock value ].
	^ lock critical: aBlock ifBusy: anotherBlock
]

{ #category : 'limits' }
WasmStore >> fuel [
	"What is left of the fuel, or nil when it has no limit."

	fuelLimit ifFalse: [ ^ nil ].
	^ self evaluate: [ self nativeFuel ]
]

{ #category : 'limits' }
WasmStore >> fuel: aNumber [
	"How many instructions my modules can execute from now on, about. When there is none left, a call ends with a WasmOutOfFuelError. Unlike the time, this is the same on every computer."

	self checkIsMetered.
	self setFuel: aNumber.
	fuelLimit := true
]

{ #category : 'accessing' }
WasmStore >> handle [

	^ handle
]

{ #category : 'references' }
WasmStore >> heldObjects [
	"The objects of Pharo that my modules hold, or held before the last garbage collection."

	^ objects select: [ :each | each isNotNil ]
]

{ #category : 'functions' }
WasmStore >> hostFunctionAt: anIndex [

	^ hostFunctions at: anIndex
]

{ #category : 'private' }
WasmStore >> indexFor: anObject [

	| index |
	freeObjects ifEmpty: [
			objects addLast: anObject.
			^ objects size ].
	index := freeObjects removeLast.
	objects at: index put: anObject.
	^ index
]

{ #category : 'initialization' }
WasmStore >> initialize [
	"By default a memory can have 1 GiB, and a table 10 million elements. There can be 100 instances, 100 tables and 10 memories."

	super initialize.
	lock := WasmLock new.
	hostFunctions := OrderedCollection new.
	objects := OrderedCollection new.
	freeObjects := OrderedCollection new.
	limits := {
		          (2 ** 30).
		          10000000.
		          100.
		          100.
		          10 }.
	fuelLimit := false
]

{ #category : 'limits' }
WasmStore >> instanceCountLimit: aNumber [
	"How many instances I can hold. None of them goes away before me."

	self limit: 3 to: aNumber
]

{ #category : 'testing' }
WasmStore >> isOpen [

	^ handle isOpen
]

{ #category : 'accessing' }
WasmStore >> library [

	^ engine library
]

{ #category : 'private' }
WasmStore >> limit: anIndex to: aNumber [

	limits at: anIndex put: aNumber.
	self applyLimits
]

{ #category : 'limits' }
WasmStore >> memoryCountLimit: aNumber [
	"How many memories I can hold. With #memoryLimit:, this bounds what all my modules take together."

	self limit: 5 to: aNumber
]

{ #category : 'limits' }
WasmStore >> memoryLimit [

	^ limits first
]

{ #category : 'limits' }
WasmStore >> memoryLimit: aNumber [
	"How many bytes each memory of my modules can have. A module that starts with more is refused with a WasmLimitError. For one that asks for more while it runs, its instruction memory.grow answers -1."

	self limit: 1 to: aNumber
]

{ #category : 'private' }
WasmStore >> nativeFuel [
	"What C counts. An engine that does not count has always the same."

	engine configuration isMetered ifFalse: [ ^ 0 ].
	^ self library allocate: 8 during: [ :result |
			  self library check: #wasmtime_context_get_fuel with: {
					  self context.
					  result }.
			  result uint64AtOffset: 0 ]
]

{ #category : 'accessing' }
WasmStore >> number [

	^ number
]

{ #category : 'references' }
WasmStore >> objectReferredAt: anAddress [
	"The object of Pharo that a wasmtime_externref_t stands for, or nil when it stands for something of the module."

	| ticket |
	ticket := self library call: #wasmtime_externref_data with: {
			          self context.
			          anAddress }.
	^ ticket = 0 ifFalse: [ objects at: (self runtime numberOf: ticket) ]
]

{ #category : 'programs' }
WasmStore >> programRun [
	"What my module or my components get of the system, or nil for nothing."

	^ programRun
]

{ #category : 'references' }
WasmStore >> refer: anObject at: anAddress [
	"Fill a wasmtime_externref_t that stands for the object. I keep the object until no module can reach it."

	| index |
	index := self indexFor: anObject.
	(self tryToRefer: index at: anAddress) ifTrue: [ ^ self ].
	self collectNativeGarbage.
	(self tryToRefer: index at: anAddress) ifTrue: [ ^ self ].
	self releaseObjectAt: index.
	WasmLimitError signal: 'There is no room for one more reference in this store.'
]

{ #category : 'references' }
WasmStore >> referToSmallInteger: anInteger at: anAddress [
	"Fill a wasmtime_anyref_t with an integer of 31 bits."

	self library call: #wasmtime_anyref_from_i31 with: {
			self context.
			(anInteger bitAnd: 16rFFFFFFFF).
			anAddress }
]

{ #category : 'references' }
WasmStore >> releaseObjectAt: anIndex [

	objects at: anIndex put: nil.
	freeObjects addLast: anIndex
]

{ #category : 'accessing' }
WasmStore >> runtime [

	^ engine runtime
]

{ #category : 'private' }
WasmStore >> setFuel: aNumber [

	self evaluate: [
			self library check: #wasmtime_context_set_fuel with: {
					self context.
					aNumber } ]
]

{ #category : 'private' }
WasmStore >> sliceSize: aNumber [
	"How much fuel a module uses before the other processes of Pharo get their turn. 10 million take some milliseconds."

	self evaluate: [
			self library check: #wasmtime_context_fuel_async_yield_interval with: {
					self context.
					aNumber } ]
]

{ #category : 'references' }
WasmStore >> smallIntegerReferredAt: anAddress [
	"The integer in a wasmtime_anyref_t, or nil when it holds something else."

	^ self library allocate: 8 during: [ :result |
			  (self library test: #wasmtime_anyref_i31_get_s with: {
					   self context.
					   anAddress.
					   result }) ifTrue: [ result int32AtOffset: 0 ] ]
]

{ #category : 'limits' }
WasmStore >> tableCountLimit: aNumber [

	self limit: 4 to: aNumber
]

{ #category : 'limits' }
WasmStore >> tableLimit: aNumber [
	"How many elements each table can have."

	self limit: 2 to: aNumber
]

{ #category : 'running' }
WasmStore >> takeException [
	"The WasmUncaughtException for what a module threw and did not catch, or nil. I am sent where C can be used."

	^ self library allocate: ValueSize during: [ :value |
			  (self library test: #wasmtime_context_take_exception with: {
					   self context.
					   (value + ValueContent) }) ifTrue: [
					  | reference |
					  value uint8AtOffset: 0 put: 8.
					  reference := WasmReference in: self readFrom: value.
					  self library call: #wasmtime_val_unroot with: { value }.
					  WasmUncaughtException new
						  reference: reference values: reference exceptionValues;
						  yourself ] ]
]

{ #category : 'limits' }
WasmStore >> timeLimit [

	^ timeLimit
]

{ #category : 'limits' }
WasmStore >> timeLimit: aDurationOrNil [
	"How long a call can take, with the functions of Pharo that it calls. Then it ends with a WasmTimeLimitError. With nil, a call can take forever, and other processes of Pharo go on beside it."

	self checkIsMetered.
	timeLimit := aDurationOrNil
]

{ #category : 'private' }
WasmStore >> tryToRefer: anIndex at: anAddress [

	^ self library test: #wasmtime_externref_new with: {
			  self context.
			  (self runtime ticketFor: anIndex in: number).
			  (self runtime callbackNamed: #release).
			  anAddress }
]

{ #category : 'running' }
WasmStore >> waitUntil: aNumber [
	"A module sleeps until the clock shows this number of milliseconds."

	currentCall waitUntil: aNumber
]
