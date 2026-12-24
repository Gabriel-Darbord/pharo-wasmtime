"
I am a value of 16 bytes, seen as numbers of the same size.

Example:

	(WasmScriptVector laneType: 'i32' texts: #( '1' '2' '3' '4' )) objectIn: nil ""#[1 0 0 0 2 0 0 0 3 0 0 0 4 0 0 0]""

Instance variables:
- lanes: the WasmScriptNumber
"
Class {
	#name : 'WasmScriptVector',
	#superclass : 'WasmScriptValue',
	#instVars : [
		'lanes'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScriptVector class >> laneType: aName texts: aCollection [

	^ self new
		  lanes: (aCollection collect: [ :each | WasmScriptNumber type: aName text: each ]);
		  yourself
]

{ #category : 'accessing' }
WasmScriptVector >> laneSize [
	"In bytes."

	^ lanes first bitCount // 8
]

{ #category : 'initialization' }
WasmScriptVector >> lanes: aCollection [

	lanes := aCollection
]

{ #category : 'testing' }
WasmScriptVector >> matches: aByteArray in: aScript [

	^ (1 to: lanes size) allSatisfy: [ :index |
			  | bits |
			  bits := aByteArray integerAt: index - 1 * self laneSize + 1 size: self laneSize signed: false.
			  (lanes at: index) matches: bits in: aScript ]
]

{ #category : 'converting' }
WasmScriptVector >> objectIn: aScript [
	"The first lane is at the beginning, and the first byte of a lane is its lowest."

	| bytes |
	bytes := ByteArray new: 16.
	lanes withIndexDo: [ :lane :index |
			bytes
				integerAt: index - 1 * self laneSize + 1
				put: (lane objectIn: aScript)
				size: self laneSize
				signed: false ].
	^ bytes
]

{ #category : 'printing' }
WasmScriptVector >> printOn: aStream [

	aStream << '('.
	lanes do: [ :each | aStream print: each ] separatedBy: [ aStream space ].
	aStream << ')'
]
