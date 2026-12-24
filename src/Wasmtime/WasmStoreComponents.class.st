"
I am what a WasmStore knows about its components: whether they can still run, and which objects of Pharo they have.

A component knows an object of Pharo by a number, its place in my list. When a component drops the object, C tells me the number from a callback, which must be short. So the block of the user is evaluated later, by the call that is running.

When a call of a component ends in the middle, Wasmtime lets no component of the store run any more. They cannot drop their objects then, and I do it. Each object goes from my list first, so it ends once.

Example:

	| store |
	store := WasmStore new.
	store components isBroken ""false""

Instance variables:
- isBroken: whether the components of the store cannot run any more
- objects: the WasmGivenObject of each number, or nil for a number that is free
- freeNumbers: the numbers that can be used again
- dropped: the WasmGivenObject that components dropped, and whose block is still to evaluate
- abandoned: the WasmResourceHandle of the resources of components that were garbage collected in Pharo
"
Class {
	#name : 'WasmStoreComponents',
	#superclass : 'Object',
	#instVars : [
		'isBroken',
		'objects',
		'freeNumbers',
		'dropped',
		'abandoned'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'resources' }
WasmStoreComponents >> abandon: aHandle [
	"A resource of a component was garbage collected in Pharo. I am sent by the process of the finalization, which must not wait for a store."

	abandoned nextPut: aHandle
]

{ #category : 'objects' }
WasmStoreComponents >> addObject: anObject isOwned: aBoolean dropper: aBlockOrNil [
	"Answer the number that a component gets for the object."

	| entry number |
	entry := WasmGivenObject new
		         object: anObject isOwned: aBoolean dropper: aBlockOrNil;
		         yourself.
	freeNumbers ifEmpty: [
			objects addLast: entry.
			^ objects size ].
	number := freeNumbers removeLast.
	objects at: number put: entry.
	^ number
]

{ #category : 'state' }
WasmStoreComponents >> break [
	"No component can drop what it has any more. So Pharo does it, once for each object."

	isBroken ifTrue: [ ^ self ].
	isBroken := true.
	objects do: [ :each | (each isNotNil and: [ each hasEnd ]) ifTrue: [ dropped addLast: each ] ].
	objects := OrderedCollection new.
	freeNumbers := OrderedCollection new
]

{ #category : 'state' }
WasmStoreComponents >> checkUsable [

	isBroken ifTrue: [
			WasmClosedError signal:
				'An earlier call of a component in this store ended in the middle, with an error or because it was left. Its components cannot run again. Make a new instance.' ]
]

{ #category : 'resources' }
WasmStoreComponents >> closeAbandoned [
	"Let the components drop the resources that nobody in Pharo can use any more. Each of them goes first, so closing it can use me again."

	[ isBroken ] whileFalse: [ (abandoned nextOrNil ifNil: [ ^ self ]) close ]
]

{ #category : 'objects' }
WasmStoreComponents >> dropObjects [
	"Each object goes first, and then its block is evaluated. So this happens once, whatever the block does. An error in it does not keep the others."

	dropped ifEmpty: [ ^ self ].
	[ dropped removeFirst drop ] ensure: [ self dropObjects ]
]

{ #category : 'initialization' }
WasmStoreComponents >> initialize [

	super initialize.
	isBroken := false.
	objects := OrderedCollection new.
	freeNumbers := OrderedCollection new.
	dropped := OrderedCollection new.
	abandoned := WaitfreeQueue new
]

{ #category : 'testing' }
WasmStoreComponents >> isBroken [

	^ isBroken
]

{ #category : 'objects' }
WasmStoreComponents >> isOwnedAt: aNumber [
	"Whether a component has the object for good, and not only for a call."

	^ (objects at: aNumber) isOwned
]

{ #category : 'objects' }
WasmStoreComponents >> objectAt: aNumber [

	^ (objects at: aNumber) object
]

{ #category : 'objects' }
WasmStoreComponents >> objectWasDroppedAt: aNumber [
	"I am called from C. What the user wrote for this is evaluated later, in the process of the call: see #dropObjects."

	| entry |
	entry := objects at: aNumber.
	self removeObjectAt: aNumber.
	entry hasEnd ifTrue: [ dropped addLast: entry ]
]

{ #category : 'objects' }
WasmStoreComponents >> objects [
	"The objects of Pharo that components have now."

	^ objects select: [ :each | each isNotNil ] thenCollect: [ :each | each object ]
]

{ #category : 'objects' }
WasmStoreComponents >> removeObjectAt: aNumber [
	"Answer the object. When I am broken, it is gone already."

	| entry |
	entry := objects at: aNumber ifAbsent: [ ^ nil ].
	objects at: aNumber put: nil.
	freeNumbers addLast: aNumber.
	^ entry object
]
