Extension { #name : 'WasmWitRecord' }

{ #category : '*Wasmtime-Development' }
WasmWitRecord >> randomValueFrom: someRandomValues [

	| record |
	record := OrderedDictionary new.
	fieldNames with: fieldTypes do: [ :fieldName :type | record at: fieldName put: (type randomValueFrom: someRandomValues) ].
	^ record
]

{ #category : '*Wasmtime-Development' }
WasmWitRecord >> writeWaveOf: anObject on: aStream [

	aStream << ${.
	fieldNames with: fieldTypes do: [ :fieldName :type |
			fieldName == fieldNames first ifFalse: [ aStream << ', ' ].
			aStream << fieldName << ': '.
			type writeWaveOf: (anObject at: fieldName) on: aStream ].
	aStream << $}
]
