"
I read one file out of an archive in the format .tar.gz, in which the modules of others are published. Pharo reads the compression, but not the format tar.

Example, an archive that holds nothing:

	(WasmTarArchive on: (ByteArray new: 1024)) fileNamed: 'none' ifAbsent: [ nil ]

The format is a sequence of blocks of 512 bytes. Each file has one block with its name, at 0, and its size in octal digits, at 124. The blocks of its contents follow.

Instance variables:
- bytes: the archive, without the compression
"
Class {
	#name : 'WasmTarArchive',
	#superclass : 'Object',
	#instVars : [
		'bytes'
	],
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'instance creation' }
WasmTarArchive class >> fromCompressed: aByteArray [
	"The bytes of a file .tar.gz or .tgz."

	^ self on: (GZipReadStream on: aByteArray) upToEnd asByteArray
]

{ #category : 'instance creation' }
WasmTarArchive class >> on: aByteArray [

	^ self new
		  bytes: aByteArray;
		  yourself
]

{ #category : 'initialization' }
WasmTarArchive >> bytes: aByteArray [

	bytes := aByteArray
]

{ #category : 'accessing' }
WasmTarArchive >> fileNamed: aString ifAbsent: aBlock [
	"The contents of the file with this path."

	| start |
	start := 0.
	[ start + 512 <= bytes size and: [ (bytes at: start + 1) > 0 ] ] whileTrue: [
			| size |
			size := Integer readFrom: (self textAt: start + 124 size: 12) trimBoth base: 8.
			(self textAt: start size: 100) = aString ifTrue: [ ^ bytes copyFrom: start + 513 to: start + 512 + size ].
			start := start + 512 + (size roundUpTo: 512) ].
	^ aBlock value
]

{ #category : 'private' }
WasmTarArchive >> textAt: anOffset size: aSize [
	"A text of the header, which a zero ends when it is shorter."

	^ ((bytes copyFrom: anOffset + 1 to: anOffset + aSize) copyUpTo: 0) asString
]
