"
I own a wasmtime_store_t, and the calls that run in it. A process that waits in a function of Pharo can be garbage collected with its call. The call must then be freed before the store, and the innermost first.

I am made by WasmStore. Example:

	WasmStore new close

Instance variables:
- futures: the WasmFuture of each call that has not ended, the innermost last
"
Class {
	#name : 'WasmStoreHandle',
	#superclass : 'WasmHandle',
	#instVars : [
		'futures'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'calls' }
WasmStoreHandle >> addFuture: aFuture [

	futures addLast: aFuture
]

{ #category : 'private' }
WasmStoreHandle >> free: anAddress [

	futures reverseDo: [ :each | each release ].
	super free: anAddress
]

{ #category : 'initialization' }
WasmStoreHandle >> initialize [

	super initialize.
	futures := OrderedCollection new
]

{ #category : 'calls' }
WasmStoreHandle >> releaseFuture: aFuture [
	"Drop a call that is over or left. Those that it waited for go first: they are gone already, unless something interrupted their end. Something can also have interrupted its beginning, and I do not know it then."

	| last |
	(futures includes: aFuture) ifFalse: [ ^ aFuture release ].
	[
		last := futures removeLast.
		last release.
		last == aFuture ] whileFalse
]
