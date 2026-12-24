"
I am a memory of a module: bytes, at addresses that begin with 0. A module gives and takes its strings and structures through me.

Example:

	| memory |
	memory := ((WasmModule fromText: '(module (memory (export ""data"") 1))') instantiate) at: 'data'.
	memory stringAt: 100 put: 'héllo'. ""6, the number of bytes""
	memory stringAt: 100 size: 6. ""'héllo'""
	memory uint32AtOffset: 200 put: 7.
	memory bytesAt: 200 size: 4 ""#[7 0 0 0]""

Each access is checked: outside of the memory it signals a SubscriptOutOfBounds. The numbers are little-endian, as WebAssembly has them.
"
Class {
	#name : 'WasmMemory',
	#superclass : 'WasmExtern',
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmMemory class >> in: aStore type: aType [
	"A new memory, to give to modules. The type is a WasmMemoryType."

	| library |
	library := aStore library.
	^ aStore evaluate: [
			  library allocate: MemorySize during: [ :native |
					  aType withNativeFrom: aStore engine do: [ :nativeType |
							  library
								  check: #wasmtime_memory_new
								  with: {
										  aStore context.
										  nativeType.
										  native }
								  orSignal: WasmLimitError ].
					  self in: aStore native: (native copyFrom: 1 to: MemorySize) ] ]
]

{ #category : 'accessing' }
WasmMemory class >> kind [

	^ 3
]

{ #category : 'private' }
WasmMemory >> at: anOffset size: aSize do: aBlock [
	"Give the block the address of these bytes, when all of them are mine. The memory moves when it grows, so the address is asked for each time."

	^ store evaluate: [
			  | limit |
			  limit := self nativeByteSize.
			  (anOffset isInteger and: [ anOffset >= 0 and: [ aSize >= 0 and: [ anOffset + aSize <= limit ] ] ]) ifFalse: [
					  SubscriptOutOfBounds
						  signalFor: anOffset
						  lowerBound: 0
						  upperBound: limit - aSize
						  in: self ].
			  aBlock value: (store library call: #wasmtime_memory_data with: {
						   store context.
						   nativeAddress }) + anOffset ]
]

{ #category : 'accessing' }
WasmMemory >> byteSize [

	^ store evaluate: [ self nativeByteSize ]
]

{ #category : 'bytes' }
WasmMemory >> bytesAt: anOffset put: aByteArray [

	self
		at: anOffset
		size: aByteArray size
		do: [ :address | aByteArray isEmpty ifFalse: [ LibC memCopy: aByteArray to: address size: aByteArray size ] ].
	^ aByteArray
]

{ #category : 'bytes' }
WasmMemory >> bytesAt: anOffset size: aSize [
	"A copy of some of my bytes. The size often comes from the module, so it is checked before I make room for the copy: the VM ends when it is asked for too much."

	^ self at: anOffset size: aSize do: [ :address |
			  | bytes |
			  bytes := ByteArray new: aSize.
			  aSize = 0 ifFalse: [ LibC memCopy: address to: bytes size: aSize ].
			  bytes ]
]

{ #category : 'strings' }
WasmMemory >> cStringAt: anOffset [
	"The text that begins here and ends before the first byte 0, as in C."

	^ self stringAt: anOffset size: (self indexOfZeroFrom: anOffset) - anOffset
]

{ #category : 'numbers' }
WasmMemory >> float32AtOffset: anOffset [

	^ self at: anOffset size: 4 do: [ :address | address float32AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> float32AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 4 do: [ :address | address float32AtOffset: 0 put: aNumber ]
]

{ #category : 'numbers' }
WasmMemory >> float64AtOffset: anOffset [

	^ self at: anOffset size: 8 do: [ :address | address float64AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> float64AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 8 do: [ :address | address float64AtOffset: 0 put: aNumber ]
]

{ #category : 'accessing' }
WasmMemory >> growBy: aNumber [
	"Add pages. Answer how many there were before. A WasmLimitError says that the module or the store allows no more."

	^ store evaluate: [
			  store library allocate: 8 during: [ :result |
					  store library
						  check: #wasmtime_memory_grow
						  with: {
								  store context.
								  nativeAddress.
								  aNumber.
								  result }
						  orSignal: WasmLimitError.
					  result uint64AtOffset: 0 ] ]
]

{ #category : 'private' }
WasmMemory >> indexOfZeroFrom: anOffset [
	"Look at 256 bytes at a time, because the end is not known."

	| limit start |
	limit := self byteSize.
	start := anOffset.
	[ start < limit ] whileTrue: [
			| bytes index |
			bytes := self bytesAt: start size: (256 min: limit - start).
			index := bytes indexOf: 0.
			index > 0 ifTrue: [ ^ start + index - 1 ].
			start := start + bytes size ].
	^ SubscriptOutOfBounds
		  signalFor: start
		  lowerBound: 0
		  upperBound: limit - 1
		  in: self
]

{ #category : 'inspecting' }
WasmMemory >> inspectionBytes: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Bytes'>
	| view |
	view := WasmMemoryView on: self.
	^ aBuilder newTable
		  addColumn: (SpStringTableColumn new
				   title: 'Address';
				   evaluated: [ :offset | view addressTextAt: offset ];
				   width: 90;
				   yourself);
		  addColumn: (SpStringTableColumn new
				   title: 'Bytes';
				   evaluated: [ :offset | view hexAt: offset ];
				   yourself);
		  addColumn: (SpStringTableColumn new
				   title: 'Characters';
				   evaluated: [ :offset | view charactersAt: offset ];
				   yourself);
		  items: view offsets;
		  yourself
]

{ #category : 'inspecting' }
WasmMemory >> inspectionTexts: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Texts'>
	| view |
	view := WasmMemoryView on: self.
	^ aBuilder newTable
		  addColumn: (SpStringTableColumn new
				   title: 'Address';
				   evaluated: [ :found | view addressTextAt: found key ];
				   width: 90;
				   yourself);
		  addColumn: (SpStringTableColumn new
				   title: 'Text';
				   evaluated: [ :found | found value ];
				   yourself);
		  items: view texts;
		  yourself
]

{ #category : 'numbers' }
WasmMemory >> int32AtOffset: anOffset [

	^ self at: anOffset size: 4 do: [ :address | address int32AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> int32AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 4 do: [ :address | address int32AtOffset: 0 put: aNumber ]
]

{ #category : 'numbers' }
WasmMemory >> int64AtOffset: anOffset [

	^ self at: anOffset size: 8 do: [ :address | WasmIntegerType readInt64At: address offset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> int64AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 8 do: [ :address | address int64AtOffset: 0 put: aNumber ]
]

{ #category : 'accessing' }
WasmMemory >> kindName [

	^ 'memory'
]

{ #category : 'private' }
WasmMemory >> nativeByteSize [

	^ store library call: #wasmtime_memory_data_size with: {
			  store context.
			  nativeAddress }
]

{ #category : 'accessing' }
WasmMemory >> pageCount [

	^ store evaluate: [
			  store library call: #wasmtime_memory_size with: {
					  store context.
					  nativeAddress } ]
]

{ #category : 'strings' }
WasmMemory >> stringAt: anOffset put: aString [
	"Write the text in UTF-8. Answer how many bytes it takes."

	^ (self bytesAt: anOffset put: aString utf8Encoded asByteArray) size
]

{ #category : 'strings' }
WasmMemory >> stringAt: anOffset size: aSize [
	"The text of some of my bytes, which are in UTF-8."

	^ WasmText from: (self bytesAt: anOffset size: aSize)
]

{ #category : 'numbers' }
WasmMemory >> uint16AtOffset: anOffset [

	^ self at: anOffset size: 2 do: [ :address | address uint16AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> uint16AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 2 do: [ :address | address uint16AtOffset: 0 put: aNumber ]
]

{ #category : 'numbers' }
WasmMemory >> uint32AtOffset: anOffset [

	^ self at: anOffset size: 4 do: [ :address | address uint32AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> uint32AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 4 do: [ :address | address uint32AtOffset: 0 put: aNumber ]
]

{ #category : 'numbers' }
WasmMemory >> uint64AtOffset: anOffset [

	^ self at: anOffset size: 8 do: [ :address | address uint64AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> uint64AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 8 do: [ :address | address uint64AtOffset: 0 put: aNumber ]
]

{ #category : 'numbers' }
WasmMemory >> uint8AtOffset: anOffset [

	^ self at: anOffset size: 1 do: [ :address | address uint8AtOffset: 0 ]
]

{ #category : 'numbers' }
WasmMemory >> uint8AtOffset: anOffset put: aNumber [

	^ self at: anOffset size: 1 do: [ :address | address uint8AtOffset: 0 put: aNumber ]
]
