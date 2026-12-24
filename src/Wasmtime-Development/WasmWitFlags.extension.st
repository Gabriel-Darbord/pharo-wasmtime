Extension { #name : 'WasmWitFlags' }

{ #category : '*Wasmtime-Development' }
WasmWitFlags >> randomValueFrom: someRandomValues [

	^ (flagNames select: [ :each | someRandomValues boolean ]) asSet
]

{ #category : '*Wasmtime-Development' }
WasmWitFlags >> writeWaveOf: anObject on: aStream [
	"In the order of the type, since a Set has none."

	aStream << ${.
	(flagNames select: [ :each | anObject includes: each ]) do: [ :each | aStream << each ] separatedBy: [ aStream << ', ' ].
	aStream << $}
]
