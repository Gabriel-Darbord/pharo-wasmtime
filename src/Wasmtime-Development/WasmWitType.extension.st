Extension { #name : 'WasmWitType' }

{ #category : '*Wasmtime-Development' }
WasmWitType >> randomValueFrom: someRandomValues [
	"One of my values, made with a WasmRandomValues. A resource has none, and a map is not in WAVE."

	self error: ('There are no random values of type {1}' format: { self })
]

{ #category : '*Wasmtime-Development' }
WasmWitType >> waveOf: anObject [

	^ String streamContents: [ :stream | self writeWaveOf: anObject on: stream ]
]

{ #category : '*Wasmtime-Development' }
WasmWitType >> writeWaveOf: anObject as: aType in: aName on: aStream [
	"A case with what it holds, or only the case when there is no type."

	aStream << aName.
	aType ifNil: [ ^ self ].
	aStream << '('.
	aType writeWaveOf: anObject on: aStream.
	aStream << ')'
]

{ #category : '*Wasmtime-Development' }
WasmWitType >> writeWaveOf: anObject on: aStream [
	"Write one of my values as WAVE, the text form that the command wasmtime reads."

	self error: ('WAVE has no values of type {1}' format: { self })
]
