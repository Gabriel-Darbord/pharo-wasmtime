"
I am a resource that Pharo gives to the components of WasmResourceCheck, where I am called a blob. I count how often a component dropped me: once, or never when I was only lent.

Example:

	(WasmCountedObject size: 5) end; ends ""1""

Instance variables:
- size: a number that the component can ask for
- ends: how often I was dropped
"
Class {
	#name : 'WasmCountedObject',
	#superclass : 'Object',
	#instVars : [
		'size',
		'ends'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'instance creation' }
WasmCountedObject class >> size: aNumber [

	^ self new
		  size: aNumber;
		  yourself
]

{ #category : 'running' }
WasmCountedObject >> end [

	ends := ends + 1
]

{ #category : 'accessing' }
WasmCountedObject >> ends [

	^ ends
]

{ #category : 'initialization' }
WasmCountedObject >> initialize [

	super initialize.
	ends := 0
]

{ #category : 'accessing' }
WasmCountedObject >> size [
	"What the component gets for the method size."

	^ size
]

{ #category : 'initialization' }
WasmCountedObject >> size: aNumber [

	size := aNumber
]
