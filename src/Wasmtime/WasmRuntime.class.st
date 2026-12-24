"
I am the library of Wasmtime in use, from its loading to the end of the VM. I make the default engine, I own the functions of Pharo that C calls, and I run one call into WebAssembly at a time.

I am valid in one run of the VM only. After the image was saved and started again, my class makes another one of me, and what was made with me signals a WasmClosedError.

Example:

	WasmRuntime current defaultEngine

How C calls Pharo. Each function that C calls gets one integer from us, a ticket. It names a store, and something in this store: a block, a call, an object. I find the store with it. There are only five callbacks, whatever the number of blocks given to modules and components.

Instance variables:
- library: the WasmLibrary, open
- session: the session of the image in which the library was loaded
- stores: the WasmStore by number, held weakly
- lastStoreNumber: the number given last
- worker: the WasmWorker that runs the code of C which can call Pharo
- callbacks: the functions of Pharo that C calls, by name
- defaultEngine: the engine of the modules that name none
"
Class {
	#name : 'WasmRuntime',
	#superclass : 'Object',
	#instVars : [
		'library',
		'session',
		'stores',
		'lastStoreNumber',
		'callbacks',
		'defaultEngine',
		'worker'
	],
	#pools : [
		'WasmLayout'
	],
	#classInstVars : [
		'current',
		'currentLock',
		'loaded'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'accessing' }
WasmRuntime class >> current [
	"The library in use. The first time in each run of the VM, find it and load it. Only this needs the lock: a process that is suspended meanwhile stops nobody who has the library already."

	current ifNotNil: [ :runtime | runtime isValid ifTrue: [ ^ runtime ] ].
	^ currentLock critical: [
			  (current isNotNil and: [ current isValid ]) ifFalse: [ current := self on: WasmLibrary find ].
			  current ]
]

{ #category : 'class initialization' }
WasmRuntime class >> initialize [

	currentLock := WasmLock new.
	loaded := #(  )
]

{ #category : 'instance creation' }
WasmRuntime class >> on: aLibrary [
	"Open the library and use it. I keep every runtime until the end of the VM: a store calls Pharo while it is freed, so the garbage collector must never take the callbacks together with the store."

	| runtime |
	aLibrary open.
	runtime := self new
		           library: aLibrary;
		           yourself.
	loaded := (loaded select: [ :each | each isValid ]) copyWith: runtime.
	^ runtime
]

{ #category : 'class initialization' }
WasmRuntime class >> reset [
	"Look for the library again the next time. What exists goes on with the one that it has."

	currentLock critical: [ current := nil ]
]

{ #category : 'initialization' }
WasmRuntime >> addCallback: aName types: types returns: aType doing: aBlock [

	callbacks at: aName put: (TFCallback
			 forCallback: aBlock
			 parameters: types
			 returnType: aType
			 runner: TFSameThreadRunner uniqueInstance)
]

{ #category : 'callbacks' }
WasmRuntime >> call: aTicket caller: aCaller arguments: arguments results: results continuation: continuation [
	"A module calls a function of Pharo. I do not run it here: I only note it, and the module is suspended. The process that called the module runs the function then, see WasmCall."

	| store call |
	store := self storeOf: aTicket.
	call := store currentCall.
	call
		function: (store hostFunctionAt: (self numberOf: aTicket))
		caller: aCaller
		arguments: arguments
		results: results.
	continuation pointerAtOffset: 0 put: (self callbackNamed: #resume).
	continuation uint64AtOffset: ContinuationEnvironment put: (self ticketFor: call number in: store number).
	continuation uint64AtOffset: ContinuationFinalizer put: 0
]

{ #category : 'accessing' }
WasmRuntime >> callbackNamed: aName [
	"The address of one of my functions, for C."

	^ (callbacks at: aName) thunk
]

{ #category : 'initialization' }
WasmRuntime >> createCallbacks [
	"Pharo runs each of these blocks in a process of high priority, while C waits for the answer. They must be short, and never signal an error."

	| ticket address |
	ticket := TFBasicType uint64.
	address := TFBasicType pointer.
	callbacks := Dictionary new.
	self
		addCallback: #call
		types: {
				ticket.
				address.
				address.
				ticket.
				address.
				ticket.
				address.
				address }
		returns: TFBasicType void
		doing: [ :function :caller :arguments :argumentCount :results :resultCount :trap :continuation |
				self
					call: function
					caller: caller
					arguments: arguments
					results: results
					continuation: continuation ].
	self
		addCallback: #resume
		types: { ticket }
		returns: TFBasicType uint8
		doing: [ :call | self resume: call ].
	self
		addCallback: #release
		types: { ticket }
		returns: TFBasicType void
		doing: [ :object | self releaseObject: object ].
	self createComponentCallbacks
]

{ #category : 'initialization' }
WasmRuntime >> createComponentCallbacks [
	"The same for components. #drop answers the address of an error, and 0 is none."

	| ticket address |
	ticket := TFBasicType uint64.
	address := TFBasicType pointer.
	self
		addCallback: #componentCall
		types: {
				ticket.
				address.
				address.
				address.
				ticket.
				address.
				ticket.
				address.
				address }
		returns: TFBasicType void
		doing: [ :function :context :type :arguments :argumentCount :results :resultCount :error :continuation |
				self
					call: function
					caller: context
					arguments: arguments
					results: results
					continuation: continuation ].
	self
		addCallback: #drop
		types: {
				ticket.
				address.
				TFBasicType uint32 }
		returns: TFBasicType uint64
		doing: [ :store :context :number |
				self dropObject: number in: store.
				0 ]
]

{ #category : 'running' }
WasmRuntime >> critical: aBlock [
	"Run C code that may call Pharo. One process at a time, and in a process that nobody can interrupt: see WasmWorker."

	^ worker evaluate: aBlock
]

{ #category : 'accessing' }
WasmRuntime >> defaultEngine [

	^ defaultEngine ifNil: [ defaultEngine := WasmEngine on: self configuration: WasmConfiguration new ]
]

{ #category : 'callbacks' }
WasmRuntime >> dropObject: aNumber in: aTicket [
	"A component dropped an object of Pharo, and says its number. The store is gone when all its objects are dropped together."

	(self storeOf: aTicket) ifNotNil: [ :store | store components objectWasDroppedAt: aNumber ]
]

{ #category : 'initialization' }
WasmRuntime >> initialize [

	super initialize.
	session := Smalltalk session.
	stores := WeakValueDictionary new.
	lastStoreNumber := 0.
	worker := WasmWorker new.
	self createCallbacks
]

{ #category : 'testing' }
WasmRuntime >> isValid [
	"Whether the memory of C that I know is still there."

	^ session == Smalltalk session
]

{ #category : 'owning' }
WasmRuntime >> keep: aHandle at: anAddress releasedBy: aName named: aString for: anOwner [

	aHandle
		runtime: self
		address: anAddress
		releaser: aName
		description: aString.
	FinalizationRegistry default add: anOwner finalizer: aHandle.
	^ aHandle
]

{ #category : 'accessing' }
WasmRuntime >> library [

	^ library
]

{ #category : 'initialization' }
WasmRuntime >> library: aLibrary [

	library := aLibrary
]

{ #category : 'stores' }
WasmRuntime >> numberOf: aTicket [

	^ aTicket bitAnd: 16rFFFFFFFF
]

{ #category : 'owning' }
WasmRuntime >> own: anAddress releasedBy: aName named: aString for: anOwner [
	"Keep a new object of C until its owner is closed or garbage collected."

	^ self
		  keep: WasmHandle new
		  at: anAddress
		  releasedBy: aName
		  named: aString
		  for: anOwner
]

{ #category : 'stores' }
WasmRuntime >> register: aStore [
	"Give the store its number."

	^ self critical: [
			  lastStoreNumber := lastStoreNumber + 1.
			  stores at: lastStoreNumber put: aStore.
			  lastStoreNumber ]
]

{ #category : 'callbacks' }
WasmRuntime >> releaseObject: aTicket [
	"No module can reach this object of Pharo any more. The store is gone when all its objects are released together."

	(self storeOf: aTicket) ifNotNil: [ :store | store releaseObjectAt: (self numberOf: aTicket) ]
]

{ #category : 'callbacks' }
WasmRuntime >> resume: aTicket [
	"Wasmtime asks whether the function of Pharo is done. 1 is yes."

	^ ((self storeOf: aTicket) callAt: (self numberOf: aTicket)) resume asBit
]

{ #category : 'stores' }
WasmRuntime >> storeOf: aTicket [
	"The store that gave the ticket, or nil when it is gone."

	^ stores at: (aTicket bitShift: -32) ifAbsent: [ nil ]
]

{ #category : 'stores' }
WasmRuntime >> ticketFor: aNumber in: aStoreNumber [
	"The integer that C keeps for us."

	^ (aStoreNumber bitShift: 32) + aNumber
]
