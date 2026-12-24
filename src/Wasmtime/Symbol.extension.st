Extension { #name : 'Symbol' }

{ #category : '*Wasmtime' }
Symbol >> asWasmValueType [

	^ WasmValueType named: self
]
