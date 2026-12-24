"
I test how text in UTF-8 is read, in names of a module and in its memory.

	WasmTextTest suite run
"
Class {
	#name : 'WasmTextTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Library',
	#package : 'Wasmtime-Tests',
	#tag : 'Library'
}

{ #category : 'accessing' }
WasmTextTest >> mark [

	^ (Character value: 16rFEFF) asString
]

{ #category : 'tests' }
WasmTextTest >> testMarkIsKept [

	{
		self mark.
		('a' , self mark).
		(self mark , 'a').
		('a' , self mark , self mark , 'b').
		(self mark , self mark) } do: [ :each | self assert: (WasmText from: each utf8Encoded) equals: each ]
]

{ #category : 'tests' }
WasmTextTest >> testNamesOfExports [
	"Three names that differ by one character."

	| instance |
	instance := self instanceFrom: '(module
	(func (export "a") (result i32) i32.const 1)
	(func (export "a\u{feff}") (result i32) i32.const 2)
	(func (export "\u{feff}") (result i32) i32.const 3)
	(func (export "\00") (result i32) i32.const 4))'.
	self assert: (instance at: 'a') value equals: 1.
	self assert: (instance at: 'a' , self mark) value equals: 2.
	self assert: (instance at: self mark) value equals: 3.
	self assert: (instance at: (Character value: 0) asString) value equals: 4
]

{ #category : 'tests' }
WasmTextTest >> testText [

	self assert: (WasmText from: #[  ]) equals: ''.
	self
		assert: (WasmText from: #[ 16r63 16rC3 16rA9 16rE2 16r82 16rAC ])
		equals: 'c' , (Character value: 233) asString , (Character value: 16r20AC) asString
]

{ #category : 'tests' }
WasmTextTest >> testWrongBytes [

	self should: [ WasmText from: #[ 16rFF ] ] raise: ZnCharacterEncodingError.
	self should: [ WasmText from: #[ 16rEF 16rBB 16rBF 16rFF ] ] raise: ZnCharacterEncodingError
]
