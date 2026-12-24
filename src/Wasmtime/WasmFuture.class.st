"
I own a wasmtime_call_future_t, which is a call that Wasmtime runs in slices, and the memory that it works with. I am made by WasmCall.

The memory begins with an address for a trap and one for an error, of 8 bytes each. What follows belongs to the kind of call.

Example:

	| future |
	future := WasmFuture on: WasmRuntime current size: 32.
	future release

Instance variables:
- runtime: the WasmRuntime
- buffer: the memory
- address: the future of C, or nil
"
Class {
	#name : 'WasmFuture',
	#superclass : 'Object',
	#instVars : [
		'runtime',
		'buffer',
		'address'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmFuture class >> on: aRuntime size: aSize [
	"The size is what the call needs beside the two addresses."

	^ self new
		  runtime: aRuntime size: aSize;
		  yourself
]

{ #category : 'accessing' }
WasmFuture >> address: anAddress [
	"The call has begun, but nothing ran yet."

	address := anAddress
]

{ #category : 'accessing' }
WasmFuture >> buffer [

	^ buffer
]

{ #category : 'testing' }
WasmFuture >> isStarted [

	^ address isNotNil
]

{ #category : 'running' }
WasmFuture >> poll [
	"Let the module run, until its end or until it waits. Answer whether it is over."

	^ runtime library test: #wasmtime_call_future_poll with: { address }
]

{ #category : 'releasing' }
WasmFuture >> release [
	"Drop the call, whether it is over or not. After the image was started again, there is nothing to free."

	buffer ifNil: [ ^ self ].
	runtime isValid ifTrue: [
			address ifNotNil: [ :future | runtime library call: #wasmtime_call_future_delete with: { future } ].
			self releaseContent.
			buffer free ].
	address := buffer := nil
]

{ #category : 'releasing' }
WasmFuture >> releaseContent [
	"Free what the memory of the call points to. Nothing, for a call that works with numbers."

	
]

{ #category : 'initialization' }
WasmFuture >> runtime: aRuntime size: aSize [

	runtime := aRuntime.
	buffer := ExternalAddress allocate: aSize + 16.
	0 to: aSize + 8 by: 8 do: [ :offset | buffer uint64AtOffset: offset put: 0 ]
]

{ #category : 'running' }
WasmFuture >> takeFailure [
	"The trap or the error that ended the call, or nil."

	| native |
	native := buffer pointerAtOffset: 0.
	native isNull ifFalse: [
			buffer uint64AtOffset: 0 put: 0.
			^ WasmFailure takeTrap: native from: runtime library ].
	native := buffer pointerAtOffset: 8.
	native isNull ifFalse: [
			buffer uint64AtOffset: 8 put: 0.
			^ WasmFailure takeError: native from: runtime library ].
	^ nil
]
