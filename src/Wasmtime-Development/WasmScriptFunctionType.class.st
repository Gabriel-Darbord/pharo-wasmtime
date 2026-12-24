"
I am the type of a function in a script of the test suite. A float goes in and out as an integer with the same bits. The suite looks at the bits of each NaN, and a Float of Pharo cannot hold all of them: a conversion between 32 and 64 bits changes some.

Example:

	WasmScriptFunctionType of: (WasmFunctionType from: #( f32 ) to: #( f32 ))
"
Class {
	#name : 'WasmScriptFunctionType',
	#superclass : 'WasmFunctionType',
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScriptFunctionType class >> of: aFunctionType [

	^ self new
		  parameters: aFunctionType parameters results: aFunctionType results;
		  yourself
]

{ #category : 'values' }
WasmScriptFunctionType >> read: aCount valuesAt: anAddress offset: anOffset in: aStore [
	"The first byte of each value is its kind: 2 for f32 and 3 for f64."

	^ (1 to: aCount) collect: [ :index |
			  | start kind |
			  start := index - 1 * 32 + anOffset.
			  kind := anAddress uint8AtOffset: start.
			  kind = 2
				  ifTrue: [ anAddress uint32AtOffset: start + 8 ]
				  ifFalse: [
						  kind = 3
							  ifTrue: [ anAddress uint64AtOffset: start + 8 ]
							  ifFalse: [ WasmValueType readValueAt: anAddress offset: start in: aStore ] ] ]
]

{ #category : 'private' }
WasmScriptFunctionType >> write: aCollection as: types to: anAddress offset: anOffset in: aStore [

	types withIndexDo: [ :type :index |
			| start value |
			start := index - 1 * 32 + anOffset.
			value := aCollection at: index.
			(#( 2 3 ) includes: type kind)
				ifTrue: [
						anAddress uint8AtOffset: start put: type kind.
						anAddress uint64AtOffset: start + 8 put: value ]
				ifFalse: [
						type
							write: value
							to: anAddress
							offset: start
							in: aStore ] ]
]
