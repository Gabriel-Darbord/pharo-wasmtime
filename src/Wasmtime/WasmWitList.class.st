"
I am the type of the lists of WIT. In Pharo a value of mine is an array, and a ByteArray for list<u8>. I take any collection with an order.

Example:

	(WasmWitList of: WasmWitString new) printString ""'list<string>'""

Instance variables:
- element: the type of the elements
"
Class {
	#name : 'WasmWitList',
	#superclass : 'WasmWitType',
	#instVars : [
		'element'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitList class >> of: aType [

	^ self new
		  element: aType;
		  yourself
]

{ #category : 'reading' }
WasmWitList class >> readFrom: anAddress with: aReader [

	^ self of: (aReader singleTypeFrom: #wasmtime_component_list_type_element of: anAddress)
]

{ #category : 'accessing' }
WasmWitList >> element [

	^ element
]

{ #category : 'initialization' }
WasmWitList >> element: aType [

	element := aType
]

{ #category : 'comparing' }
WasmWitList >> parts [

	^ { element }
]

{ #category : 'printing' }
WasmWitList >> printOn: aStream [

	aStream << 'list<'.
	aStream print: element.
	aStream << '>'
]

{ #category : 'reading' }
WasmWitList >> readContentAt: anAddress offset: anOffset with: aTransfer [

	^ element readList: (anAddress uint64AtOffset: anOffset) at: (anAddress pointerAtOffset: anOffset + VectorData) with: aTransfer
]

{ #category : 'accessing' }
WasmWitList >> valueKind [

	^ 13
]

{ #category : 'writing' }
WasmWitList >> write: anObject to: anAddress offset: anOffset with: aTransfer [
	"Another process can add elements while I write, and C has a fixed number of places. So I copy the list first."

	| elements |
	(anObject isCollection and: [ anObject isSequenceable ]) ifFalse: [ ^ self refuse: anObject ].
	elements := Array new: anObject size streamContents: [ :stream | anObject do: [ :each | stream nextPut: each ] ].
	element
		writeList: elements
		to: (aTransfer
				 newVector: #wasmtime_component_vallist_new_uninit
				 of: elements size
				 kind: self valueKind
				 at: anAddress
				 offset: anOffset)
		with: aTransfer
]
