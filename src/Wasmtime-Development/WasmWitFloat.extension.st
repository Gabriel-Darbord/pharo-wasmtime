Extension { #name : 'WasmWitFloat' }

{ #category : '*Wasmtime-Development' }
WasmWitFloat >> randomValueFrom: someRandomValues [

	^ someRandomValues floatOfBits: (self isSingle
			   ifTrue: [ 32 ]
			   ifFalse: [ 64 ])
]

{ #category : '*Wasmtime-Development' }
WasmWitFloat >> writeWaveOf: anObject on: aStream [

	anObject isNaN ifTrue: [ ^ aStream << 'nan' ].
	anObject isInfinite ifFalse: [ ^ aStream print: anObject ].
	aStream << (anObject > 0
		 ifTrue: [ 'inf' ]
		 ifFalse: [ '-inf' ])
]
