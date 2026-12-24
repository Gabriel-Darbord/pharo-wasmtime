"
I am one thing that a WASI program waits for with poll_oneoff: a time, or a file that is ready. A file is always ready here, because the input is known before the program begins.

I am made by WasmProgramRun. Example:

	WasmSubscription new readFrom: (ByteArray new: 48)

Instance variables:
- userData: 8 bytes that the program gets back
- kind: 0 for a time, 1 for a file to read, 2 for a file to write
- clock: 0 for the time of day, 1 for the time since some beginning
- timeout: in nanoseconds
- isAbsolute: whether the timeout is a time of the clock, and not a duration
- end: when I am over, in milliseconds of the clock of Pharo
"
Class {
	#name : 'WasmSubscription',
	#superclass : 'Object',
	#instVars : [
		'userData',
		'kind',
		'clock',
		'timeout',
		'isAbsolute',
		'end'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'accessing' }
WasmSubscription >> end [

	^ end
]

{ #category : 'converting' }
WasmSubscription >> event [
	"The 32 bytes that the program gets back: my data, no error, my kind. For a file, how many bytes are ready is not known: 1 says that there is something."

	| event |
	event := ByteArray new: 32.
	event uint64AtOffset: 0 put: userData.
	event uint8AtOffset: 10 put: kind.
	self isTime ifFalse: [ event uint64AtOffset: 16 put: 1 ].
	^ event
]

{ #category : 'testing' }
WasmSubscription >> isOver [

	^ Time millisecondClockValue >= end
]

{ #category : 'testing' }
WasmSubscription >> isTime [

	^ kind = 0
]

{ #category : 'testing' }
WasmSubscription >> isValid [
	"WASI has two more clocks, for the time of the processor, which cannot be waited for."

	^ kind <= 2 and: [ self isTime not or: [ clock <= 1 ] ]
]

{ #category : 'initialization' }
WasmSubscription >> readFrom: aByteArray [

	userData := aByteArray uint64AtOffset: 0.
	kind := aByteArray uint8AtOffset: 8.
	clock := aByteArray uint32AtOffset: 16.
	timeout := aByteArray uint64AtOffset: 24.
	isAbsolute := (aByteArray uint16AtOffset: 40) anyMask: 1
]

{ #category : 'initialization' }
WasmSubscription >> startWith: aBlock [
	"Begin to wait. The block answers the time of a clock in nanoseconds."

	| duration |
	duration := self isTime
		            ifTrue: [
				            isAbsolute
					            ifTrue: [ timeout - (aBlock value: clock) max: 0 ]
					            ifFalse: [ timeout ] ]
		            ifFalse: [ 0 ].
	end := Time millisecondClockValue + (duration / 1000000) ceiling
]
