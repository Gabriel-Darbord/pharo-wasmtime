"
I am one of the eight types of WIT for integers: from s8 to s64 with a sign, and from u8 to u64 without one. In Pharo my values are integers.

Example:

	(WasmWitInteger named: 'u8') maximum ""255""

Instance variables:
- name: my name in WIT
- valueKind: my number among the values of C
- minimum, maximum: my smallest and my largest value
- reader, writer: the messages that read and write my values in the memory of C
"
Class {
	#name : 'WasmWitInteger',
	#superclass : 'WasmWitType',
	#instVars : [
		'name',
		'valueKind',
		'minimum',
		'maximum',
		'reader',
		'writer'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'accessing' }
WasmWitInteger class >> all [
	"In the order of the numbers of the types in C, which begin after the one of bool. The numbers of the values have another order."

	^ {
		  (self
			   name: 's8'
			   kind: 1
			   bits: 8
			   isSigned: true
			   reader: #int8AtOffset:).
		  (self
			   name: 's16'
			   kind: 3
			   bits: 16
			   isSigned: true
			   reader: #int16AtOffset:).
		  (self
			   name: 's32'
			   kind: 5
			   bits: 32
			   isSigned: true
			   reader: #int32AtOffset:).
		  (self
			   name: 's64'
			   kind: 7
			   bits: 64
			   isSigned: true
			   reader: #int64AtOffset:).
		  (self
			   name: 'u8'
			   kind: 2
			   bits: 8
			   isSigned: false
			   reader: #uint8AtOffset:).
		  (self
			   name: 'u16'
			   kind: 4
			   bits: 16
			   isSigned: false
			   reader: #uint16AtOffset:).
		  (self
			   name: 'u32'
			   kind: 6
			   bits: 32
			   isSigned: false
			   reader: #uint32AtOffset:).
		  (self
			   name: 'u64'
			   kind: 8
			   bits: 64
			   isSigned: false
			   reader: #uint64AtOffset:) }
]

{ #category : 'instance creation' }
WasmWitInteger class >> name: aName kind: aNumber bits: aSize isSigned: aBoolean reader: aSelector [

	| count |
	count := 1 << aSize.
	^ self new
		  setName: aName kind: aNumber reader: aSelector;
		  minimum: (aBoolean
				   ifTrue: [ (count / 2) negated ]
				   ifFalse: [ 0 ])
		  maximum: (aBoolean
				   ifTrue: [ count / 2 - 1 ]
				   ifFalse: [ count - 1 ]);
		  yourself
]

{ #category : 'accessing' }
WasmWitInteger class >> named: aName [

	^ self all detect: [ :each | each printString = aName ]
]

{ #category : 'reading' }
WasmWitInteger class >> readKind: aNumber from: anAddress with: aReader [

	^ self all at: aNumber
]

{ #category : 'testing' }
WasmWitInteger >> isByte [

	^ maximum = 255
]

{ #category : 'accessing' }
WasmWitInteger >> maximum [

	^ maximum
]

{ #category : 'accessing' }
WasmWitInteger >> minimum [

	^ minimum
]

{ #category : 'initialization' }
WasmWitInteger >> minimum: aNumber maximum: anotherNumber [

	minimum := aNumber.
	maximum := anotherNumber
]

{ #category : 'comparing' }
WasmWitInteger >> parts [

	^ { name }
]

{ #category : 'printing' }
WasmWitInteger >> printOn: aStream [

	aStream << name
]

{ #category : 'reading' }
WasmWitInteger >> readContentAt: anAddress offset: anOffset with: aTransfer [
	"Not with #int64AtOffset: for a large size, see WasmIntegerType class>>#readInt64At:offset:."

	minimum < -16r80000000 ifTrue: [ ^ WasmIntegerType readInt64At: anAddress offset: anOffset ].
	^ anAddress perform: reader with: anOffset
]

{ #category : 'reading' }
WasmWitInteger >> readList: aSize at: anAddress with: aTransfer [
	"A list of bytes is a ByteArray in Pharo."

	| bytes |
	self isByte ifFalse: [ ^ super readList: aSize at: anAddress with: aTransfer ].
	bytes := ByteArray new: aSize.
	1 to: aSize do: [ :index |
	bytes at: index put: (anAddress uint8AtOffset: index - 1 * ComponentValueSize + ComponentValueContent) ].
	^ bytes
]

{ #category : 'initialization' }
WasmWitInteger >> setName: aName kind: aNumber reader: aSelector [

	name := aName.
	valueKind := aNumber.
	reader := aSelector.
	writer := (aSelector , 'put:') asSymbol
]

{ #category : 'accessing' }
WasmWitInteger >> valueKind [

	^ valueKind
]

{ #category : 'writing' }
WasmWitInteger >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	(anObject isInteger and: [ anObject between: minimum and: maximum ]) ifFalse: [ ^ self refuse: anObject ].
	anAddress perform: writer with: anOffset + ComponentValueContent with: anObject.
	anAddress uint8AtOffset: anOffset put: valueKind
]
