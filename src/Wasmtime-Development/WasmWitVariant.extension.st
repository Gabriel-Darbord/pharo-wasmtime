Extension { #name : 'WasmWitVariant' }

{ #category : '*Wasmtime-Development' }
WasmWitVariant >> randomValueFrom: someRandomValues [

	| caseName |
	caseName := someRandomValues oneOf: caseNames.
	^ (caseTypes at: (caseNames indexOf: caseName))
		  ifNil: [ caseName ]
		  ifNotNil: [ :type | caseName -> (type randomValueFrom: someRandomValues) ]
]

{ #category : '*Wasmtime-Development' }
WasmWitVariant >> writeWaveOf: anObject on: aStream [

	| caseName type |
	caseName := anObject isSymbol
		            ifTrue: [ anObject ]
		            ifFalse: [ anObject key ].
	type := caseTypes at: (caseNames indexOf: caseName).
	self
		writeWaveOf: (type ifNotNil: [ anObject value ])
		as: type
		in: caseName
		on: aStream
]
