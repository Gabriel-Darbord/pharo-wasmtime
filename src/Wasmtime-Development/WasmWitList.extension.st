Extension { #name : 'WasmWitList' }

{ #category : '*Wasmtime-Development' }
WasmWitList >> randomValueFrom: someRandomValues [

	^ (1 to: someRandomValues size) collect: [ :index | element randomValueFrom: someRandomValues ]
]

{ #category : '*Wasmtime-Development' }
WasmWitList >> writeWaveOf: anObject on: aStream [

	aStream << $[.
	anObject do: [ :each | element writeWaveOf: each on: aStream ] separatedBy: [ aStream << ', ' ].
	aStream << $]
]
