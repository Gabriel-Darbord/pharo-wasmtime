"
I am a list that grows after each question about its size, as when another process adds something at the worst moment. The tests give me to a component: the memory of C has places only for what was there when it was made.

Example:

	| list |
	list := WasmGrowingList withAll: #( 1 2 ).
	list size.
	list last ""0""

"
Class {
	#name : 'WasmGrowingList',
	#superclass : 'LinkedList',
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'accessing' }
WasmGrowingList >> size [

	| answer |
	answer := super size.
	self add: 0.
	^ answer
]
