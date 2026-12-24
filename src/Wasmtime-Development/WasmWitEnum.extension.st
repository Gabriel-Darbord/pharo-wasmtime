Extension { #name : 'WasmWitEnum' }

{ #category : '*Wasmtime-Development' }
WasmWitEnum >> randomValueFrom: someRandomValues [

	^ someRandomValues oneOf: caseNames
]

{ #category : '*Wasmtime-Development' }
WasmWitEnum >> writeWaveOf: anObject on: aStream [

	aStream << anObject
]
