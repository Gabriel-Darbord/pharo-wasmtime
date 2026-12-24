"
I am the type of a value that goes in or out of a module. I know which objects of Pharo stand for it, and write and read them in the structure wasmtime_val_t of C, which has its kind in the first byte and its content 8 bytes after.

My subclasses say which objects they take. Example:

	WasmValueType named: #i32

A symbol does as well where a type is asked:

	WasmFunctionType from: #( i32 i32 ) to: #( i64 )

Instance variables:
- name: the name in the text form of WebAssembly, such as 'i32'
- kind: the number of WASMTIME_VALTYPE_KIND in the headers of C
"
Class {
	#name : 'WasmValueType',
	#superclass : 'Object',
	#instVars : [
		'name',
		'kind'
	],
	#pools : [
		'WasmLayout'
	],
	#classInstVars : [
		'byName'
	],
	#category : 'Wasmtime-Types',
	#package : 'Wasmtime',
	#tag : 'Types'
}

{ #category : 'accessing' }
WasmValueType class >> all [
	"The types that have a short name."

	^ {
		  ((WasmIntegerType name: 'i32' kind: 0) limit: 2 ** 32).
		  ((WasmIntegerType name: 'i64' kind: 1) limit: 2 ** 64).
		  (WasmFloatType name: 'f32' kind: 2).
		  (WasmFloatType name: 'f64' kind: 3).
		  (WasmVectorType name: 'v128' kind: 4) } , WasmReferenceType allNullable
]

{ #category : 'instance creation' }
WasmValueType class >> name: aString kind: aNumber [

	^ self new
		  setName: aString kind: aNumber;
		  yourself
]

{ #category : 'accessing' }
WasmValueType class >> named: aName [
	"The type with this name in the text form of WebAssembly, such as #i32 or #externref."

	byName ifNil: [ byName := (self all collect: [ :each | each name asSymbol -> each ]) asDictionary ].
	^ byName at: aName ifAbsent: [
			  WasmArgumentError signal: ('There is no type named {1}. There are {2}.' format: {
						   aName.
						   (', ' join: byName keys sorted) }) ]
]

{ #category : 'reading' }
WasmValueType class >> readFrom: anAddress library: aLibrary [
	"The type that a wasm_valtype_t of C describes."

	^ aLibrary allocate: ValueTypeSize during: [ :details |
			  aLibrary call: #wasmtime_valtype_new with: {
					  anAddress.
					  details }.
			  [
				  | kind |
				  kind := details uint8AtOffset: 0.
				  kind < 5
					  ifTrue: [ self named: (#( i32 i64 f32 f64 v128 ) at: kind + 1) ]
					  ifFalse: [
							  WasmReferenceType
								  to: (WasmReferenceType heapKinds at: (details uint8AtOffset: ValueTypeHeapKind) + 1)
								  isNullable: (details uint8AtOffset: ValueTypeNullable) ~= 0 ] ] ensure: [ aLibrary call: #wasmtime_valtype_delete with: { details } ] ]
]

{ #category : 'reading' }
WasmValueType class >> readValueAt: anAddress offset: anOffset in: aStore [
	"The object of Pharo for a wasmtime_val_t, which stays as it is. In C this structure tells its kind."

	| kind start |
	kind := anAddress uint8AtOffset: anOffset.
	start := anOffset + ValueContent.
	kind = 0 ifTrue: [ ^ anAddress int32AtOffset: start ].
	kind = 1 ifTrue: [ ^ WasmIntegerType readInt64At: anAddress offset: start ].
	kind = 2 ifTrue: [ ^ anAddress float32AtOffset: start ].
	kind = 3 ifTrue: [ ^ anAddress float64AtOffset: start ].
	kind = 4 ifTrue: [ ^ anAddress copyFrom: start + 1 to: start + 16 ].
	^ WasmReferenceType
		  readValueOfKind: kind
		  at: anAddress
		  offset: anOffset
		  in: aStore
]

{ #category : 'comparing' }
WasmValueType >> = anObject [

	^ self class = anObject class and: [ name = anObject name ]
]

{ #category : 'converting' }
WasmValueType >> asWasmValueType [

	^ self
]

{ #category : 'comparing' }
WasmValueType >> hash [

	^ name hash
]

{ #category : 'testing' }
WasmValueType >> isReference [

	^ false
]

{ #category : 'accessing' }
WasmValueType >> kind [

	^ kind
]

{ #category : 'accessing' }
WasmValueType >> name [

	^ name
]

{ #category : 'converting' }
WasmValueType >> newNativeFrom: anEngine [
	"A new wasm_valtype_t, which belongs to the one who asked."

	^ anEngine library allocate: ValueTypeSize during: [ :details |
			  self writeDetailsTo: details.
			  anEngine library call: #wasmtime_valtype_to_wasm with: {
					  anEngine address.
					  details } ]
]

{ #category : 'printing' }
WasmValueType >> printOn: aStream [

	aStream << name
]

{ #category : 'private' }
WasmValueType >> refuse: anObject [

	WasmArgumentError signal: ('{1} is not a value of type {2}.' format: {
				 (anObject printString truncateWithElipsisTo: 100).
				 name })
]

{ #category : 'initialization' }
WasmValueType >> setName: aString kind: aNumber [

	name := aString.
	kind := aNumber
]

{ #category : 'writing' }
WasmValueType >> write: anObject to: anAddress offset: anOffset in: aStore [
	"Write a wasmtime_val_t for the object, or signal a WasmArgumentError when it is none of mine."

	self subclassResponsibility
]

{ #category : 'private' }
WasmValueType >> writeDetailsTo: anAddress [
	"Fill a wasmtime_valtype_t."

	anAddress uint8AtOffset: 0 put: kind
]
