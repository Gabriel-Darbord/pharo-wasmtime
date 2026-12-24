Extension { #name : 'WasmWitBoolean' }

{ #category : '*Wasmtime-Development' }
WasmWitBoolean >> randomValueFrom: someRandomValues [

	^ someRandomValues boolean
]

{ #category : '*Wasmtime-Development' }
WasmWitBoolean >> writeWaveOf: anObject on: aStream [

	aStream print: anObject
]
