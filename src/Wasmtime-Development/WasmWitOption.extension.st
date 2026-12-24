Extension { #name : 'WasmWitOption' }

{ #category : '*Wasmtime-Development' }
WasmWitOption >> randomValueFrom: someRandomValues [

	| value |
	someRandomValues boolean ifTrue: [ ^ nil ].
	value := content randomValueFrom: someRandomValues.
	^ content includesNil
		  ifTrue: [ WasmSome of: value ]
		  ifFalse: [ value ]
]

{ #category : '*Wasmtime-Development' }
WasmWitOption >> writeWaveOf: anObject on: aStream [

	anObject ifNil: [ ^ aStream << 'none' ].
	self
		writeWaveOf: (content includesNil
				 ifTrue: [ anObject value ]
				 ifFalse: [ anObject ])
		as: content
		in: 'some'
		on: aStream
]
