Extension { #name : 'WasmWitResult' }

{ #category : '*Wasmtime-Development' }
WasmWitResult >> randomValueFrom: someRandomValues [

	| isOk |
	isOk := someRandomValues boolean.
	^ WasmResult isOk: isOk value: ((isOk
			    ifTrue: [ okType ]
			    ifFalse: [ errorType ]) ifNotNil: [ :type | type randomValueFrom: someRandomValues ])
]

{ #category : '*Wasmtime-Development' }
WasmWitResult >> writeWaveOf: anObject on: aStream [

	anObject isOk
		ifTrue: [
				self
					writeWaveOf: anObject value
					as: okType
					in: 'ok'
					on: aStream ]
		ifFalse: [
				self
					writeWaveOf: anObject value
					as: errorType
					in: 'err'
					on: aStream ]
]
