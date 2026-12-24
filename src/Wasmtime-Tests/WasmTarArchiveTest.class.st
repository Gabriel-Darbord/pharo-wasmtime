"
I test how a file is read out of an archive, with an archive that I write myself.

Example:

	WasmTarArchiveTest run: #testFileNamed
"
Class {
	#name : 'WasmTarArchiveTest',
	#superclass : 'TestCase',
	#category : 'Wasmtime-Tests-Examples',
	#package : 'Wasmtime-Tests',
	#tag : 'Examples'
}

{ #category : 'support' }
WasmTarArchiveTest >> archive [
	"Two files, the first one longer than a block."

	^ ByteArray streamContents: [ :stream |
			  self write: (ByteArray new: 700 withAll: 7) named: 'folder/first' on: stream.
			  self write: #[ 1 2 3 ] named: 'folder/second' on: stream.
			  stream nextPutAll: (ByteArray new: 1024) ]
]

{ #category : 'tests' }
WasmTarArchiveTest >> testCompressed [

	| compressed |
	compressed := ByteArray streamContents: [ :stream |
			              (GZipWriteStream on: stream)
				              nextPutAll: self archive;
				              close ].
	self assert: ((WasmTarArchive fromCompressed: compressed) fileNamed: 'folder/second' ifAbsent: [ nil ]) equals: #[ 1 2 3 ]
]

{ #category : 'tests' }
WasmTarArchiveTest >> testFileNamed [

	| archive |
	archive := WasmTarArchive on: self archive.
	self assert: (archive fileNamed: 'folder/first' ifAbsent: [ nil ]) equals: (ByteArray new: 700 withAll: 7).
	self assert: (archive fileNamed: 'folder/second' ifAbsent: [ nil ]) equals: #[ 1 2 3 ].
	self assert: (archive fileNamed: 'folder/third' ifAbsent: [ #none ]) equals: #none
]

{ #category : 'support' }
WasmTarArchiveTest >> write: aByteArray named: aString on: aStream [

	| header size |
	header := ByteArray new: 512.
	header replaceFrom: 1 to: aString size with: aString asByteArray.
	size := aByteArray size printPaddedWith: $0 to: 11 base: 8.
	header replaceFrom: 125 to: 135 with: size asByteArray.
	aStream
		nextPutAll: header;
		nextPutAll: aByteArray;
		nextPutAll: (ByteArray new: (aByteArray size roundUpTo: 512) - aByteArray size)
]
