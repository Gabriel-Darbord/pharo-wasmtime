"
I download the official C library of Wasmtime, in the version that this binding is written for, and unpack it. Nothing in this project calls me: a download happens only when you ask for it.

I refuse an archive whose SHA-256 is not the one written in my code. I keep the library, its headers and its licence.

Example:

	WasmDownloader new download

The library is then found without a path. To put it in another place, or to use an archive that you already have:

	WasmDownloader new
		directory: '/opt/wasmtime';
		install: '/tmp/wasmtime-v52.0.1-x86_64-linux-c-api.tar.xz'.
	WasmLibrary path: '/opt/wasmtime'

The archives for macOS and Linux are in the format xz, which Pharo cannot read. The command tar of the system unpacks them, after I checked them. On Linux, tar needs the program xz.

Instance variables:
- target: the system and the processor, such as 'Linux x64'
- directory: where to unpack
"
Class {
	#name : 'WasmDownloader',
	#superclass : 'Object',
	#instVars : [
		'target',
		'directory'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'accessing' }
WasmDownloader class >> archives [
	"For each system and processor, the name of the archive in the release and its SHA-256, as GitHub gives them."

	^ {
		  ('Linux arm64'
		   -> #( 'wasmtime-v52.0.1-aarch64-linux-c-api.tar.xz' '5d4362d027f65428c39c2b79fd1f59c757770efdff33dacd6e419c56efad6bc3' )).
		  ('Linux x64'
		   -> #( 'wasmtime-v52.0.1-x86_64-linux-c-api.tar.xz' 'a700878350b2bd6ac51396504acb7c5ef89817dd8e72f9e8a7be5888396c65e2' )).
		  ('macOS arm64'
		   -> #( 'wasmtime-v52.0.1-aarch64-macos-c-api.tar.xz' '225fea0c00601820a3e6a61a6cc1ad7556c48c4aaab18058901470aaf2524fbf' )).
		  ('macOS x64'
		   -> #( 'wasmtime-v52.0.1-x86_64-macos-c-api.tar.xz' 'e62ccab87aa7276cb3acd9e295fb00eee9e29ad1f4f53e1d117af6a6f47e3e89' )).
		  ('Windows arm64'
		   -> #( 'wasmtime-v52.0.1-aarch64-windows-c-api.zip' '9d9ec846d20109cb2c9dd39a209fce16bb98991b063673d831b8b83e093d7c66' )).
		  ('Windows x64'
		   -> #( 'wasmtime-v52.0.1-x86_64-windows-c-api.zip' '18fea985003c81a45cbd63d705d0009f53ec01675dce560dc8701db0ff020c02' )) }
		  asDictionary
]

{ #category : 'accessing' }
WasmDownloader class >> defaultDirectory [

	^ FileLocator localDirectory asFileReference / 'wasmtime' / WasmLibrary version
]

{ #category : 'private' }
WasmDownloader >> archive [

	^ self class archives at: target ifAbsent: [
			  WasmLibraryError signal:
				  ('This binding knows no archive of Wasmtime {1} for {2}, only for {3}. Build the library from its source, and give its path with WasmLibrary path:.'
					   format: {
							   WasmLibrary version.
							   target.
							   (', ' join: self class archives keys sorted) }) ]
]

{ #category : 'accessing' }
WasmDownloader >> archiveName [

	^ self archive first
]

{ #category : 'private' }
WasmDownloader >> check: aFile [

	| found |
	found := (SHA256 hashMessage: (aFile binaryReadStreamDo: [ :stream | stream upToEnd ])) hex.
	found = self checksum ifFalse: [
			WasmLibraryError signal: ('{1} is not the archive {2}, or it is damaged: its SHA-256 is {3} instead of {4}.' format: {
						 aFile fullName.
						 self archiveName.
						 found.
						 self checksum }) ]
]

{ #category : 'accessing' }
WasmDownloader >> checksum [

	^ self archive second
]

{ #category : 'accessing' }
WasmDownloader >> directory [

	^ directory
]

{ #category : 'accessing' }
WasmDownloader >> directory: aFile [

	directory := aFile asFileReference
]

{ #category : 'downloading' }
WasmDownloader >> download [
	"Download the archive, check it, unpack it, and answer the file of the library."

	| file |
	directory ensureCreateDirectory.
	file := directory / self archiveName.
	^ [
		  self downloadTo: file.
		  self install: file ] ensure: [ file ensureDelete ]
]

{ #category : 'private' }
WasmDownloader >> downloadTo: aFile [

	[
		ZnClient new
			enforceHttpSuccess: true;
			url: self url;
			downloadTo: aFile ]
		on: Error
		do: [ :error |
				WasmLibraryError signal: ('{1} cannot be downloaded: {2}' format: {
							 self url.
							 error description }) ]
]

{ #category : 'initialization' }
WasmDownloader >> initialize [

	super initialize.
	target := WasmBinaryFormat thisTarget.
	directory := self class defaultDirectory
]

{ #category : 'downloading' }
WasmDownloader >> install: anArchive [
	"Check an archive that is already on the disk, unpack it, and answer the file of the library. I keep the library and its licence.
	They are unpacked beside their place, and moved when they are whole: the VM can die when it loads half a library."

	| archive unpacking library |
	archive := anArchive asFileReference.
	self check: archive.
	unpacking := directory / 'unpacking'.
	^ [
		  unpacking ensureDeleteAll.
		  unpacking ensureCreateDirectory.
		  (self archiveName endsWith: '.zip')
			  ifTrue: [ self unzip: archive to: unpacking ]
			  ifFalse: [ self untar: archive to: unpacking ].
		  library := (WasmLibrary fileIn: unpacking target: target) ifNil: [ self refuseToUnpack: archive ].
		  self move: unpacking / 'LICENSE' to: directory / 'LICENSE'.
		  self move: library to: directory / 'lib' / library basename ] ensure: [ unpacking ensureDeleteAll ]
]

{ #category : 'private' }
WasmDownloader >> move: aFile to: aDestination [

	aDestination parent ensureCreateDirectory.
	aDestination ensureDelete.
	aFile moveTo: aDestination.
	^ aDestination
]

{ #category : 'private' }
WasmDownloader >> quoted: aFile [
	"The path as one word for the shell."

	^ '''{1}''' format: { (aFile fullName copyReplaceAll: '''' with: '''\''''') }
]

{ #category : 'private' }
WasmDownloader >> refuseToUnpack: aFile [

	^ WasmLibraryError signal:
		  ('{1} was not unpacked in {2}. The command tar of the system does this, and on Linux it needs the program xz: install the package xz-utils or xz.'
			   format: {
					   aFile fullName.
					   directory fullName })
]

{ #category : 'accessing' }
WasmDownloader >> target: aString [
	"The system and the processor, such as 'Linux arm64', when it is not those of this VM."

	target := aString
]

{ #category : 'private' }
WasmDownloader >> unpack: aMember to: aDirectory [

	| name file |
	name := (aMember fileName copyReplaceAll: '\' with: '/') copyAfter: $/.
	(name endsWith: '.lib') ifTrue: [ ^ self ].
	file := aDirectory resolve: name.
	file parent ensureCreateDirectory.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: aMember contents asByteArray ]
]

{ #category : 'private' }
WasmDownloader >> untar: aFile to: aDirectory [
	"The names in the archive begin with its own directory, which is left out. The static library is left out as well."

	LibC runCommand: ('tar -xf {1} -C {2} --strip-components=1 --exclude=''*.a''' format: {
				 (self quoted: aFile).
				 (self quoted: aDirectory) })
]

{ #category : 'private' }
WasmDownloader >> unzip: aFile to: aDirectory [

	aFile binaryReadStreamDo: [ :stream |
		(ZipArchive new readFrom: stream) members do: [ :member | member isDirectory ifFalse: [ self unpack: member to: aDirectory ] ] ]
]

{ #category : 'accessing' }
WasmDownloader >> url [

	^ 'https://github.com/bytecodealliance/wasmtime/releases/download/v{1}/{2}' format: {
			  WasmLibrary version.
			  self archiveName }
]
