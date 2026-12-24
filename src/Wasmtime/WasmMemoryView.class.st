"
I show the bytes of a memory in lines of 16, and the texts that are in it. The inspector uses me.

Example:

	| memory view |
	memory := (WasmModule fromText: '(module (memory (export ""data"") 1) (data (i32.const 32) ""Hello, Pharo""))') instantiate at: 'data'.
	view := WasmMemoryView on: memory.
	view hexAt: 32. ""'48 65 6C 6C 6F 2C 20 50 68 61 72 6F 00 00 00 00'""
	view charactersAt: 32. ""'Hello, Pharo....'""
	view texts ""an OrderedCollection(32->'Hello, Pharo')""

I read a line when it is shown, so a large memory costs nothing. When another process uses the store, or when the store is closed, I show nothing instead of waiting: the inspector works in the process of the windows of Pharo, which must go on.

Instance variables:
- memory: the WasmMemory
"
Class {
	#name : 'WasmMemoryView',
	#superclass : 'Object',
	#instVars : [
		'memory'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmMemoryView class >> on: aMemory [

	^ self new
		  memory: aMemory;
		  yourself
]

{ #category : 'private' }
WasmMemoryView >> addTextOf: someBytes from: start to: end in: aCollection [

	end - start + 1 < self minimumTextSize ifTrue: [ ^ self ].
	aCollection add: start - 1 -> (someBytes copyFrom: start to: end) asString
]

{ #category : 'accessing' }
WasmMemoryView >> addressTextAt: anOffset [

	^ anOffset printStringBase: 16 length: 8 padded: true
]

{ #category : 'accessing' }
WasmMemoryView >> byteSize [

	^ memory store evaluate: [ memory byteSize ] ifBusy: [ 0 ]
]

{ #category : 'private' }
WasmMemoryView >> bytesAt: anOffset size: aSize [
	"The bytes that are there, or none."

	^ memory store evaluate: [ memory bytesAt: anOffset size: (aSize min: memory byteSize - anOffset) ] ifBusy: [ #[  ] ]
]

{ #category : 'accessing' }
WasmMemoryView >> charactersAt: anOffset [
	"The bytes that are ASCII characters, and a point for each other."

	^ (self bytesAt: anOffset size: self lineSize)
		  collect: [ :byte |
				  (self isPrintable: byte)
					  ifTrue: [ byte asCharacter ]
					  ifFalse: [ $. ] ]
		  as: String
]

{ #category : 'accessing' }
WasmMemoryView >> hexAt: anOffset [

	^ String streamContents: [ :stream |
			  (self bytesAt: anOffset size: self lineSize)
				  do: [ :byte |
						  byte
							  printOn: stream
							  base: 16
							  length: 2
							  padded: true ]
				  separatedBy: [ stream space ] ]
]

{ #category : 'testing' }
WasmMemoryView >> isPrintable: aByte [

	^ aByte between: 32 and: 126
]

{ #category : 'accessing' }
WasmMemoryView >> lineSize [

	^ 16
]

{ #category : 'accessing' }
WasmMemoryView >> maximumTextCount [

	^ 1000
]

{ #category : 'initialization' }
WasmMemoryView >> memory: aMemory [

	memory := aMemory
]

{ #category : 'accessing' }
WasmMemoryView >> minimumTextSize [

	^ 4
]

{ #category : 'accessing' }
WasmMemoryView >> offsets [
	"The addresses at which my lines begin."

	^ 0 to: self byteSize - 1 by: self lineSize
]

{ #category : 'accessing' }
WasmMemoryView >> searchedSize [

	^ 4 * 1024 * 1024
]

{ #category : 'accessing' }
WasmMemoryView >> texts [
	"The texts of ASCII characters in my first bytes, each with its address, as the command strings finds them. I stop after a number of them, because a memory can be large."

	| texts start bytes |
	texts := OrderedCollection new.
	bytes := self bytesAt: 0 size: self searchedSize.
	start := nil.
	bytes withIndexDo: [ :byte :index |
			(self isPrintable: byte)
				ifTrue: [ start ifNil: [ start := index ] ]
				ifFalse: [
						start ifNotNil: [
								self
									addTextOf: bytes
									from: start
									to: index - 1
									in: texts ].
						start := nil.
						texts size = self maximumTextCount ifTrue: [ ^ texts ] ] ].
	start ifNotNil: [
			self
				addTextOf: bytes
				from: start
				to: bytes size
				in: texts ].
	^ texts
]
