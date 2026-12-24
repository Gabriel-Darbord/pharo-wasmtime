"
I describe something that a module gives to those who use it.

Example:

	(WasmModule fromText: '(module (func (export ""one"") (result i32) i32.const 1))') exports first

Instance variables:
- name: its name
- type: its WasmExternType
"
Class {
	#name : 'WasmExport',
	#superclass : 'Object',
	#instVars : [
		'name',
		'type'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'instance creation' }
WasmExport class >> name: aString type: aType [

	^ self new
		  name: aString type: aType;
		  yourself
]

{ #category : 'accessing' }
WasmExport >> fullName [

	^ name
]

{ #category : 'accessing' }
WasmExport >> name [

	^ name
]

{ #category : 'initialization' }
WasmExport >> name: aString type: aType [

	name := aString.
	type := aType
]

{ #category : 'printing' }
WasmExport >> printOn: aStream [
	"Such as: function add (i32 i32) -> (i32)"

	aStream << type kindName << ' ' << self fullName << ' '; print: type
]

{ #category : 'accessing' }
WasmExport >> type [

	^ type
]
