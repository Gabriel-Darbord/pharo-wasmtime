"
I test reading and writing the memory of a module from Pharo. Example:

	WasmMemoryTest run: #testOutside
"
Class {
	#name : 'WasmMemoryTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'private' }
WasmMemoryTest >> memory [
	"One page that can grow to two."

	^ (self instanceFrom: '(module (memory (export "memory") 1 2))') at: 'memory'
]

{ #category : 'tests' }
WasmMemoryTest >> testBytes [

	| memory |
	memory := self memory.
	self assert: memory byteSize equals: 65536.
	memory bytesAt: 65533 put: #[ 1 2 3 ].
	self assert: (memory bytesAt: 65532 size: 4) equals: #[ 0 1 2 3 ].
	self assert: (memory bytesAt: 65536 size: 0) equals: #[  ]
]

{ #category : 'tests' }
WasmMemoryTest >> testGrow [

	| memory |
	memory := self memory.
	memory uint8AtOffset: 9 put: 9.
	self assert: (memory growBy: 1) equals: 1.
	self assert: memory pageCount equals: 2.
	self assert: (memory uint8AtOffset: 9) equals: 9.
	self assert: (memory uint8AtOffset: 131071) equals: 0.
	self should: [ memory growBy: 1 ] raise: WasmLimitError
]

{ #category : 'tests' }
WasmMemoryTest >> testImpossibleMemory [

	| store |
	self needLibrary.
	store := WasmStore new.
	#( #( -1 nil ) #( 0 -1 ) #( 18446744073709551616 nil ) ) do: [ :each |
		self should: [ WasmMemory in: store type: (WasmMemoryType from: each first to: each second) ] raise: WasmArgumentError ].
	self
		should: [ WasmMemory in: store type: (WasmMemoryType from: 5 to: 1) ]
		raise: WasmError
		whoseDescriptionIncludes: 'maximum'
		description: 'Wasmtime says what is wrong'
]

{ #category : 'tests' }
WasmMemoryTest >> testLargeIntegers [
	"A primitive of the VM is wrong for some of these."

	| instance memory same |
	instance := (WasmModule fromText:
		             '(module (memory (export "data") 1) (func (export "same") (param i64) (result i64) local.get 0))') instantiate.
	memory := instance at: 'data'.
	same := instance at: 'same'.
	(59 to: 63) do: [ :exponent |
			#( -2 -1 0 1 ) do: [ :difference |
					| number |
					number := (2 ** exponent + difference) negated max: (2 ** 63) negated.
					{
						number.
						(number negated min: 2 ** 63 - 1) } do: [ :each |
							self assert: (same value: each) equals: each.
							memory int64AtOffset: 8 put: each.
							self assert: (memory int64AtOffset: 8) equals: each ] ] ]
]

{ #category : 'tests' }
WasmMemoryTest >> testMemoryMadeInPharo [

	| store memory module |
	self needLibrary.
	store := WasmStore new.
	memory := WasmMemory in: store type: (WasmMemoryType from: 1 to: 2).
	memory uint32AtOffset: 8 put: 42.
	module := WasmModule fromText: '(module
		(import "env" "memory" (memory 1))
		(func (export "load") (param i32) (result i32) local.get 0 i32.load))'.
	self
		assert: (((module instantiateIn: store with: [ :given | given at: 'env' at: 'memory' put: memory ]) at: 'load') value: 8)
		equals: 42
]

{ #category : 'tests' }
WasmMemoryTest >> testNumbers [

	| memory |
	memory := self memory.
	self assert: (memory uint32AtOffset: 0) equals: 0.
	memory int32AtOffset: 8 put: -2.
	self assert: (memory int32AtOffset: 8) equals: -2.
	self assert: (memory uint32AtOffset: 8) equals: 16rFFFFFFFE.
	self assert: (memory uint16AtOffset: 8) equals: 16rFFFE.
	self assert: (memory uint8AtOffset: 8) equals: 16rFE.
	memory uint8AtOffset: 1 put: 1.
	self assert: (memory uint16AtOffset: 0) equals: 256.
	memory uint16AtOffset: 0 put: 513.
	self assert: (memory bytesAt: 0 size: 3) equals: #[ 1 2 0 ].
	memory int64AtOffset: 16 put: -1.
	self assert: (memory uint64AtOffset: 16) equals: 2 ** 64 - 1.
	memory uint64AtOffset: 16 put: 5.
	self assert: (memory int64AtOffset: 16) equals: 5.
	memory uint32AtOffset: 16 put: 6.
	self assert: (memory int64AtOffset: 16) equals: 6.
	memory float64AtOffset: 24 put: 0.1.
	self assert: (memory float64AtOffset: 24) equals: 0.1.
	memory float32AtOffset: 24 put: 0.5.
	self assert: (memory float32AtOffset: 24) equals: 0.5
]

{ #category : 'tests' }
WasmMemoryTest >> testOutside [

	| memory |
	memory := self memory.
	self should: [ memory uint8AtOffset: 65536 ] raise: SubscriptOutOfBounds.
	self should: [ memory uint32AtOffset: 65533 ] raise: SubscriptOutOfBounds.
	self should: [ memory uint32AtOffset: 65533 put: 0 ] raise: SubscriptOutOfBounds.
	self should: [ memory uint8AtOffset: -1 ] raise: SubscriptOutOfBounds.
	self should: [ memory bytesAt: 65530 put: (ByteArray new: 7) ] raise: SubscriptOutOfBounds.
	self should: [ memory bytesAt: 0 size: 2 ** 40 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
WasmMemoryTest >> testStringWithoutEnd [

	| memory |
	memory := self memory.
	memory uint8AtOffset: 65535 put: 1.
	self should: [ memory cStringAt: 65535 ] raise: SubscriptOutOfBounds.
	self should: [ memory cStringAt: 65536 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
WasmMemoryTest >> testStrings [
	"A text takes its bytes in UTF-8."

	| memory text |
	memory := self memory.
	text := 'caf' , 233 asCharacter asString.
	self assert: (memory stringAt: 4 put: text) equals: 5.
	self assert: (memory stringAt: 4 size: 5) equals: text.
	self assert: (memory cStringAt: 4) equals: text.
	memory stringAt: 0 put: (String new: 600 withAll: $a).
	self assert: (memory cStringAt: 0) size equals: 600
]
