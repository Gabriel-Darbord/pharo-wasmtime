"
I check the choice of the archive, its checksum and how it is unpacked. I download nothing.

	WasmDownloaderTest suite run

Instance variables:
- directory: a directory of the disk, which is deleted after the test
"
Class {
	#name : 'WasmDownloaderTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory'
	],
	#category : 'Wasmtime-Tests-Library',
	#package : 'Wasmtime-Tests',
	#tag : 'Library'
}

{ #category : 'private' }
WasmDownloaderTest >> downloaderFor: aTarget [

	^ WasmDownloader new
		  target: aTarget;
		  directory: directory / 'it''s installed';
		  yourself
]

{ #category : 'running' }
WasmDownloaderTest >> setUp [

	super setUp.
	directory := FileLocator temp asFileReference / UUID new asString.
	directory createDirectory
]

{ #category : 'running' }
WasmDownloaderTest >> tearDown [

	directory ensureDeleteAll.
	super tearDown
]

{ #category : 'tests' }
WasmDownloaderTest >> testArchiveWithAnotherChecksumIsRefused [

	| file downloader |
	file := directory / 'archive.tar.xz'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: #[ 1 2 3 ] ].
	downloader := self downloaderFor: 'Linux x64'.
	self
		should: [ downloader install: file ]
		raise: WasmLibraryError
		whoseDescriptionIncludes: downloader checksum
		description: 'It gives the checksum that it expects'.
	self deny: downloader directory exists
]

{ #category : 'tests' }
WasmDownloaderTest >> testEachArchiveHasAnAddressAndAChecksum [

	WasmDownloader archives keysDo: [ :target |
			| downloader |
			downloader := self downloaderFor: target.
			self assert: (downloader url includesSubstring: '/v' , WasmLibrary version , '/wasmtime-v' , WasmLibrary version).
			self assert: downloader checksum size equals: 64 ]
]

{ #category : 'tests' }
WasmDownloaderTest >> testTargetWithoutAnArchive [

	self should: [ (self downloaderFor: 'Linux riscv64') download ] raise: WasmLibraryError withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'no archive of Wasmtime').
			self assert: (error messageText includesSubstring: 'WasmLibrary path:') ]
]

{ #category : 'tests' }
WasmDownloaderTest >> testTheLibraryIsUnpackedWhole [
	"The archive is made here, with the names that those of the releases have. A second archive takes the place of the first one."

	| tree archive installed |
	tree := directory / 'wasmtime-v1'.
	(tree / 'lib') ensureCreateDirectory.
	(tree / 'include' / 'wasmtime') ensureCreateDirectory.
	#( 'LICENSE' 'include/wasmtime.h' 'include/wasmtime/error.h' 'lib/libwasmtime.so' 'lib/libwasmtime.a' ) do: [ :name |
		(tree resolve: name) writeStreamDo: [ :stream | stream nextPutAll: name ] ].
	archive := directory / 'archive.tar'.
	self
		assert: (LibC runCommand: ('tar -cf ''{1}'' -C ''{2}'' wasmtime-v1' format: {
						  archive fullName.
						  directory fullName }))
		equals: 0.
	2 timesRepeat: [ installed := (self uncheckedDownloaderFor: 'Linux x64') install: archive ].
	self assert: installed equals: directory / 'it''s installed' / 'lib' / 'libwasmtime.so'.
	self assert: installed contents equals: 'lib/libwasmtime.so'.
	self
		assertCollection: ((directory / 'it''s installed') allFiles collect: [ :each | each basename ])
		hasSameElements: #( 'LICENSE' 'wasmtime.h' 'error.h' 'libwasmtime.so' )
]

{ #category : 'tests' }
WasmDownloaderTest >> testTheLibraryOfWindowsIsUnpackedWhole [

	| archive zip installed |
	zip := ZipArchive new.
	zip addString: 'the licence' as: 'wasmtime-v1/LICENSE'.
	zip addString: 'the headers' as: 'wasmtime-v1/include/wasmtime.h'.
	zip addString: 'the library' as: 'wasmtime-v1/lib/wasmtime.dll'.
	zip addString: 'the static one' as: 'wasmtime-v1/lib/wasmtime.lib'.
	archive := directory / 'archive.zip'.
	zip writeToFile: archive.
	installed := (self uncheckedDownloaderFor: 'Windows x64') install: archive.
	self assert: installed equals: directory / 'it''s installed' / 'lib' / 'wasmtime.dll'.
	self assert: installed contents equals: 'the library'
]

{ #category : 'private' }
WasmDownloaderTest >> uncheckedDownloaderFor: aTarget [

	^ WasmUncheckedDownloader new
		  target: aTarget;
		  directory: directory / 'it''s installed';
		  yourself
]
