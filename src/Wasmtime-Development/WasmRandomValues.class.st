"
I make random values for the types of WIT. The values that programs get wrong come more often than by chance: the smallest and the largest number, zero, infinity, the empty text, and characters of each length in UTF-8.

Example:

	| values |
	values := WasmRandomValues seed: 42.
	values valueFor: (WasmWitList of: WasmWitString new)

The same seed gives the same values. Each type knows how to make one of its own, see WasmWitType>>#randomValueFrom:.

Instance variables:
- random: the Random
"
Class {
	#name : 'WasmRandomValues',
	#superclass : 'Object',
	#instVars : [
		'random'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'instance creation' }
WasmRandomValues class >> seed: aNumber [

	^ self new
		  random: (Random seed: aNumber);
		  yourself
]

{ #category : 'private' }
WasmRandomValues >> bits: aSize [
	"In pieces, because one number of a Random has less than 64 bits."

	^ (1 to: aSize by: 16) inject: 0 into: [ :bits :index | bits << 16 + (random nextInteger: 1 << 16) - 1 ]
]

{ #category : 'accessing' }
WasmRandomValues >> boolean [

	^ (random nextInteger: 2) = 1
]

{ #category : 'accessing' }
WasmRandomValues >> character [
	"One of those that need one, two, three or four bytes in UTF-8, on both sides of the numbers that are no characters."

	| range |
	range := self oneOf: #( #( 0 127 ) #( 32 126 ) #( 128 2047 ) #( 2048 55295 ) #( 57344 65535 ) #( 65536 1114111 ) ).
	^ Character value: (self integerFrom: range first to: range last)
]

{ #category : 'accessing' }
WasmRandomValues >> floatOfBits: aSize [
	"Any bits are a number, but most of these numbers are very large or very small."

	self boolean ifTrue: [ ^ (self integerFrom: -100000 to: 100000) / 8.0 ].
	self boolean ifTrue: [
			^ self oneOf: {
					  0.0.
					  -0.0.
					  1.0.
					  -1.5.
					  Float nan.
					  Float infinity.
					  Float infinity negated } ].
	^ aSize = 32
		  ifTrue: [ Float fromIEEE32Bit: (self bits: 32) ]
		  ifFalse: [ Float fromIEEE64Bit: (self bits: 64) ]
]

{ #category : 'accessing' }
WasmRandomValues >> integerFrom: aMinimum to: aMaximum [
	"Often one of the ends, or a small number."

	(random nextInteger: 4) = 1 ifTrue: [
			^ self oneOf: {
					  aMinimum.
					  aMaximum.
					  (0 max: aMinimum).
					  (1 max: aMinimum) } ].
	^ (self bits: 64) \\ (aMaximum - aMinimum + 1) + aMinimum
]

{ #category : 'accessing' }
WasmRandomValues >> oneOf: aCollection [

	^ aCollection at: (random nextInteger: aCollection size)
]

{ #category : 'initialization' }
WasmRandomValues >> random: aRandom [

	random := aRandom
]

{ #category : 'accessing' }
WasmRandomValues >> size [
	"Of a list or a text. Small ones are enough, since lists are in each other."

	^ (random nextInteger: 6) - 1
]

{ #category : 'accessing' }
WasmRandomValues >> string [

	^ (1 to: self size * 3) collect: [ :index | self character ] as: String
]

{ #category : 'accessing' }
WasmRandomValues >> valueFor: aType [

	^ aType randomValueFrom: self
]
