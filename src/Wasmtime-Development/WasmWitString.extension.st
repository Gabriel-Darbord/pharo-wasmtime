Extension { #name : 'WasmWitString' }

{ #category : '*Wasmtime-Development' }
WasmWitString >> randomValueFrom: someRandomValues [

	^ someRandomValues string
]

{ #category : '*Wasmtime-Development' }
WasmWitString >> writeWaveOf: anObject on: aStream [

	| character |
	character := WasmWitCharacter new.
	aStream << $".
	anObject do: [ :each | character writeEscaped: each on: aStream ].
	aStream << $"
]
