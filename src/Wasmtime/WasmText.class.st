"
I read text in UTF-8 as WebAssembly means it: every character counts, the one of code 16rFEFF too.

Pharo's own decoder takes that character for a mark at the start of a file and leaves it out, wherever it is. Two names of a module that differ would then be equal, and a name made of this one character cannot be read at all.

Example:

	(WasmText from: #[ 16r61 16rEF 16rBB 16rBF ]) size >>> 2
"
Class {
	#name : 'WasmText',
	#superclass : 'Object',
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'decoding' }
WasmText class >> from: someBytes [
	"Pharo reads the text between two characters 16rFEFF. In UTF-8 their three bytes are found nowhere inside another character. Bytes that are no UTF-8 signal the error of Pharo."

	| mark parts |
	mark := #[ 16rEF 16rBB 16rBF ].
	(someBytes indexOfSubCollection: mark startingAt: 1) isZero ifTrue: [ ^ someBytes utf8Decoded ].
	parts := OrderedCollection new.
	someBytes splitOn: mark do: [ :part | parts add: part utf8Decoded ].
	^ (Character value: 16rFEFF) asString join: parts
]
