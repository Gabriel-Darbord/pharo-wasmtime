Extension { #name : 'WasmWitTuple' }

{ #category : '*Wasmtime-Development' }
WasmWitTuple >> randomValueFrom: someRandomValues [

	^ elements collect: [ :type | type randomValueFrom: someRandomValues ]
]

{ #category : '*Wasmtime-Development' }
WasmWitTuple >> writeWaveOf: anObject on: aStream [

	aStream << $(.
	elements withIndexDo: [ :type :index |
			index = 1 ifFalse: [ aStream << ', ' ].
			type writeWaveOf: (anObject at: index) on: aStream ].
	aStream << $)
]
