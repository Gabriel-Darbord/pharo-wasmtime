"
I am the type of a global variable of a module.

Example:

	WasmGlobalType of: #i32 isMutable: true

Instance variables:
- content: the WasmValueType of its value
- isMutable: whether it can change
"
Class {
	#name : 'WasmGlobalType',
	#superclass : 'WasmExternType',
	#instVars : [
		'content',
		'isMutable'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'private' }
WasmGlobalType class >> castName [

	^ #wasm_externtype_as_globaltype_const
]

{ #category : 'instance creation' }
WasmGlobalType class >> of: aType isMutable: aBoolean [

	^ self new
		  content: aType asWasmValueType isMutable: aBoolean;
		  yourself
]

{ #category : 'comparing' }
WasmGlobalType >> = anObject [

	^ self class = anObject class and: [ content = anObject content and: [ isMutable = anObject isMutable ] ]
]

{ #category : 'accessing' }
WasmGlobalType >> content [

	^ content
]

{ #category : 'initialization' }
WasmGlobalType >> content: aType isMutable: aBoolean [

	content := aType.
	isMutable := aBoolean
]

{ #category : 'comparing' }
WasmGlobalType >> hash [

	^ content hash bitXor: isMutable hash
]

{ #category : 'accessing' }
WasmGlobalType >> isMutable [

	^ isMutable
]

{ #category : 'accessing' }
WasmGlobalType >> kindName [

	^ 'global'
]

{ #category : 'printing' }
WasmGlobalType >> printOn: aStream [

	aStream << (isMutable
		 ifTrue: [ 'mutable ' ]
		 ifFalse: [ 'constant ' ]) << content name
]

{ #category : 'reading' }
WasmGlobalType >> readFrom: anAddress library: aLibrary [

	self
		content: (WasmValueType readFrom: (aLibrary call: #wasm_globaltype_content with: { anAddress }) library: aLibrary)
		isMutable: (aLibrary call: #wasm_globaltype_mutability with: { anAddress }) = 1
]

{ #category : 'converting' }
WasmGlobalType >> withNativeFrom: anEngine do: aBlock [
	"Give the block a wasm_globaltype_t, which is freed afterwards."

	| native |
	native := anEngine library call: #wasm_globaltype_new with: {
			          (content newNativeFrom: anEngine).
			          isMutable asBit }.
	^ [ aBlock value: native ] ensure: [ anEngine library call: #wasm_globaltype_delete with: { native } ]
]
