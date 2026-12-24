"
I am the type of the handles of a resource, own<file> or borrow<file>. Who gives an own handle gives the resource away. Who gives a borrow handle lends it for the time of the call.

In Pharo a resource of the component is a WasmResource. A resource that Pharo gave is the object itself.

Example:

	| component |
	component := WasmComponent fromText: '(component (import ""my:app/files"" (instance
		(export ""file"" (type $file (sub resource)))
		(export ""size"" (func (param ""of"" (borrow $file)) (result u64))))))'.
	((component imports at: 'my:app/files') items at: 'size') parameterTypes first printString ""'borrow<file>'""

Instance variables:
- resource: the WasmWitResource
- isOwned: whether the handle gives the resource away
"
Class {
	#name : 'WasmWitHandle',
	#superclass : 'WasmWitType',
	#instVars : [
		'resource',
		'isOwned'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitHandle class >> of: aResource isOwned: aBoolean [

	^ self new
		  resource: aResource isOwned: aBoolean;
		  yourself
]

{ #category : 'reading' }
WasmWitHandle class >> readKind: aNumber from: anAddress with: aReader [
	"In C the number 21 is for own, and 22 for borrow."

	^ self of: (aReader resourceAt: anAddress) isOwned: aNumber = 21
]

{ #category : 'accessing' }
WasmWitHandle >> droppedResource [

	^ isOwned ifTrue: [ resource ]
]

{ #category : 'testing' }
WasmWitHandle >> isOwned [

	^ isOwned
]

{ #category : 'comparing' }
WasmWitHandle >> parts [

	^ {
		  resource.
		  isOwned }
]

{ #category : 'printing' }
WasmWitHandle >> printOn: aStream [

	aStream
		<< (isOwned
				 ifTrue: [ 'own<' ]
				 ifFalse: [ 'borrow<' ]);
		<< (resource name ifNil: [ 'resource without a name' ]);
		<< '>'
]

{ #category : 'reading' }
WasmWitHandle >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ aTransfer readHandle: self at: (anAddress pointerAtOffset: anOffset)
]

{ #category : 'accessing' }
WasmWitHandle >> resource [

	^ resource
]

{ #category : 'initialization' }
WasmWitHandle >> resource: aResource isOwned: aBoolean [

	resource := aResource.
	isOwned := aBoolean
]

{ #category : 'accessing' }
WasmWitHandle >> valueKind [

	^ 21
]

{ #category : 'writing' }
WasmWitHandle >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	aTransfer
		write: anObject
		asHandle: self
		to: anAddress
		offset: anOffset
]
