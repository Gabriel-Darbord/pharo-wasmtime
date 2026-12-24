Extension { #name : 'WasmWitInteger' }

{ #category : '*Wasmtime-Development' }
WasmWitInteger >> randomValueFrom: someRandomValues [

	^ someRandomValues integerFrom: minimum to: maximum
]

{ #category : '*Wasmtime-Development' }
WasmWitInteger >> writeWaveOf: anObject on: aStream [

	aStream print: anObject
]
