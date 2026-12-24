"
I am a number, known by its bits. A float can also be any NaN of a kind: a canonical one has only the first bit of its fraction set, and an arithmetic one has at least that bit.

Example:

	(WasmScriptNumber bitCount: 32 text: 'nan:canonical') matches: 16rFFC00000 in: nil ""true""

Instance variables:
- bitCount: 8, 16, 32 or 64
- text: the number in decimal digits, or nan:canonical or nan:arithmetic
"
Class {
	#name : 'WasmScriptNumber',
	#superclass : 'WasmScriptValue',
	#instVars : [
		'bitCount',
		'text'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScriptNumber class >> bitCount: aNumber text: aString [

	^ self new
		  bitCount: aNumber text: aString;
		  yourself
]

{ #category : 'instance creation' }
WasmScriptNumber class >> type: aName text: aString [
	"The type is a letter and the number of bits, such as i32 or f64."

	^ self bitCount: aName allButFirst asInteger text: aString
]

{ #category : 'accessing' }
WasmScriptNumber >> bitCount [

	^ bitCount
]

{ #category : 'initialization' }
WasmScriptNumber >> bitCount: aNumber text: aString [

	bitCount := aNumber.
	text := aString
]

{ #category : 'private' }
WasmScriptNumber >> canonicalNaN [
	"The bits without the sign: all of the exponent, and the first of the fraction."

	^ bitCount = 32
		  ifTrue: [ 16r7FC00000 ]
		  ifFalse: [ 16r7FF8000000000000 ]
]

{ #category : 'testing' }
WasmScriptNumber >> matches: anObject in: aScript [

	| bits |
	bits := self unsigned: anObject.
	text = 'nan:canonical' ifTrue: [ ^ (bits bitClear: 2 ** (bitCount - 1)) = self canonicalNaN ].
	text = 'nan:arithmetic' ifTrue: [ ^ (bits bitAnd: self canonicalNaN) = self canonicalNaN ].
	^ bits = (self objectIn: aScript)
]

{ #category : 'converting' }
WasmScriptNumber >> objectIn: aScript [
	"My bits, as a number without a sign."

	^ self unsigned: text asInteger
]

{ #category : 'printing' }
WasmScriptNumber >> printOn: aStream [

	aStream << text
]

{ #category : 'private' }
WasmScriptNumber >> unsigned: anInteger [

	^ anInteger bitAnd: 2 ** bitCount - 1
]
