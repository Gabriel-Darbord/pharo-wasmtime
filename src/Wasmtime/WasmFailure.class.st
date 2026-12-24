"
I am what Wasmtime tells about something that failed. I copy it from a wasmtime_error_t or a wasm_trap_t, and free this one, so that no error keeps memory of C.

I am no exception, because I am often read on another stack than the one where the error must appear. I make the exception when I am asked.

Example:

	| library |
	library := WasmRuntime current library.
	(library withCString: '(module' do: [ :text |
		library allocate: 16 during: [ :bytes |
			library failureOf: #wasmtime_wat2wasm with: { text. 7. bytes } ] ]) message

Instance variables:
- message: the text of Wasmtime
- code: the number of the trap, or nil when it is not a trap
- exitStatus: the number with which a component ended itself, or nil
- frames: the WasmFrame of the module, the innermost first
"
Class {
	#name : 'WasmFailure',
	#superclass : 'Object',
	#instVars : [
		'message',
		'code',
		'frames',
		'exitStatus'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'instance creation' }
WasmFailure class >> takeError: anAddress from: aLibrary [
	"Copy a wasmtime_error_t, and free it."

	^ [
		  self new
			  readError: anAddress from: aLibrary;
			  yourself ] ensure: [ aLibrary call: #wasmtime_error_delete with: { anAddress } ]
]

{ #category : 'instance creation' }
WasmFailure class >> takeTrap: anAddress from: aLibrary [
	"Copy a wasm_trap_t, and free it."

	^ [
		  self new
			  readTrap: anAddress from: aLibrary;
			  yourself ] ensure: [ aLibrary call: #wasm_trap_delete with: { anAddress } ]
]

{ #category : 'accessing' }
WasmFailure class >> trapSign [
	"What comes before the name of a trap in a text of Wasmtime."

	^ 'wasm trap: '
]

{ #category : 'converting' }
WasmFailure >> asComponentErrorOr: anErrorClass [
	"The exception for me, when I ended a call of a component. C gives a trap as an error there, and only its text says which one."

	| start text |
	start := message findString: self class trapSign.
	start = 0 ifTrue: [ ^ self asErrorOr: anErrorClass ].
	text := (message copyFrom: start + self class trapSign size to: message size) copyUpTo: Character lf.
	^ WasmTrap forNativeText: text frames: frames
]

{ #category : 'converting' }
WasmFailure >> asErrorOr: anErrorClass [
	"The exception for me. The class is for an error that is no trap and no end of a program."

	code ifNotNil: [ ^ WasmTrap forCode: code frames: frames ].
	exitStatus ifNotNil: [
			^ WasmExit new
				  status: exitStatus;
				  yourself ].
	^ anErrorClass new
		  messageText: message;
		  yourself
]

{ #category : 'accessing' }
WasmFailure >> code [

	^ code
]

{ #category : 'accessing' }
WasmFailure >> frames [

	^ frames
]

{ #category : 'private' }
WasmFailure >> framesFrom: aLibrary with: aBlock [
	"The block has a wasm_frame_vec_t filled, which holds an address for each frame."

	^ aLibrary allocate: VectorSize during: [ :vector |
			  aBlock value: vector.
			  [
				  | addresses |
				  addresses := vector pointerAtOffset: VectorData.
				  (1 to: (vector uint64AtOffset: 0)) collect: [ :index |
					  WasmFrame readFrom: (addresses pointerAtOffset: (index - 1) * 8) library: aLibrary ] ] ensure: [
				  aLibrary call: #wasm_frame_vec_delete with: { vector } ] ]
]

{ #category : 'testing' }
WasmFailure >> isAboutLimit [
	"Whether a store refused to make something because of its limits. Only the text says it."

	^ #( 'exceeds memory limits' 'exceeds table limits' 'resource limit exceeded' ) anySatisfy: [ :each |
		  message includesSubstring: each ]
]

{ #category : 'accessing' }
WasmFailure >> message [

	^ message
]

{ #category : 'accessing' }
WasmFailure >> message: aString [

	message := aString
]

{ #category : 'initialization' }
WasmFailure >> readError: anAddress from: aLibrary [

	message := (aLibrary takeBytesFrom: [ :vector |
			            aLibrary call: #wasmtime_error_message with: {
					            anAddress.
					            vector } ]) utf8Decoded.
	aLibrary allocate: 8 during: [ :result |
			(aLibrary test: #wasmtime_error_exit_status with: {
					 anAddress.
					 result }) ifTrue: [ exitStatus := result uint32AtOffset: 0 ] ].
	frames := self framesFrom: aLibrary with: [ :vector |
			          aLibrary call: #wasmtime_error_wasm_trace with: {
					          anAddress.
					          vector } ]
]

{ #category : 'initialization' }
WasmFailure >> readTrap: anAddress from: aLibrary [
	"The message ends with a zero."

	message := ((aLibrary takeBytesFrom: [ :vector |
			             aLibrary call: #wasm_trap_message with: {
					             anAddress.
					             vector } ]) copyWithout: 0) utf8Decoded.
	aLibrary allocate: 8 during: [ :result |
			(aLibrary test: #wasmtime_trap_code with: {
					 anAddress.
					 result }) ifTrue: [ code := result uint8AtOffset: 0 ] ].
	frames := self framesFrom: aLibrary with: [ :vector |
			          aLibrary call: #wasm_trap_trace with: {
					          anAddress.
					          vector } ]
]

{ #category : 'signalling' }
WasmFailure >> signalAs: anErrorClass [

	^ (self asErrorOr: anErrorClass) signal
]
