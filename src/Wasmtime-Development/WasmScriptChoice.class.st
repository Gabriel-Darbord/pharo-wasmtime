"
I am one of several values. Some instructions may give another result on another processor.

Example:

	(WasmScriptChoice of: { (WasmScriptNumber bitCount: 32 text: '1'). (WasmScriptNumber bitCount: 32 text: '2') }) matches: 2 in: nil ""true""

Instance variables:
- choices: the values that are right
"
Class {
	#name : 'WasmScriptChoice',
	#superclass : 'WasmScriptValue',
	#instVars : [
		'choices'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScriptChoice class >> of: someValues [

	^ self new
		  choices: someValues;
		  yourself
]

{ #category : 'initialization' }
WasmScriptChoice >> choices: someValues [

	choices := someValues
]

{ #category : 'testing' }
WasmScriptChoice >> matches: anObject in: aScript [

	^ choices anySatisfy: [ :each | each matches: anObject in: aScript ]
]

{ #category : 'converting' }
WasmScriptChoice >> objectIn: aScript [
	"A script only expects me."

	^ self shouldNotImplement
]

{ #category : 'printing' }
WasmScriptChoice >> printOn: aStream [

	choices do: [ :each | aStream print: each ] separatedBy: [ aStream << ' or ' ]
]
