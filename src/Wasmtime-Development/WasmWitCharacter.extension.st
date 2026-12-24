Extension { #name : 'WasmWitCharacter' }

{ #category : '*Wasmtime-Development' }
WasmWitCharacter >> randomValueFrom: someRandomValues [

	^ someRandomValues character
]

{ #category : '*Wasmtime-Development' }
WasmWitCharacter >> writeEscaped: aCharacter on: aStream [
	"With its number, but for what ASCII has without a special meaning."

	| code |
	code := aCharacter asInteger.
	((code between: 32 and: 126) and: [ ('"\''' includes: aCharacter) not ]) ifTrue: [ ^ aStream nextPut: aCharacter ].
	aStream << '\u{' << (code printStringBase: 16) asLowercase << '}'
]

{ #category : '*Wasmtime-Development' }
WasmWitCharacter >> writeWaveOf: anObject on: aStream [

	aStream << $'.
	self writeEscaped: anObject on: aStream.
	aStream << $'
]
