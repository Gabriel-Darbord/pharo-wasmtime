"
I am for a map of WIT what WasmGrowingList is for a list: I get one more entry after each question about my size.

Example:

	| dictionary |
	dictionary := WasmGrowingDictionary new.
	dictionary size. ""0""
	dictionary at: '0' ""0""

"
Class {
	#name : 'WasmGrowingDictionary',
	#superclass : 'Dictionary',
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'accessing' }
WasmGrowingDictionary >> size [

	| answer |
	answer := super size.
	self at: answer asString put: 0.
	^ answer
]
