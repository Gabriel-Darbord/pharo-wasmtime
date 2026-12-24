"
I download a file and refuse it when its SHA-256 is not the one written in my code. My subclasses say which file, and what to do with it.

Example, with my subclass for the library of Wasmtime:

	WasmDownloader new url

Instance variables:
- directory: where to put what I download
"
Class {
	#name : 'WasmArchiveDownloader',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'testing' }
WasmArchiveDownloader class >> isAbstract [

	^ self == WasmArchiveDownloader
]

{ #category : 'accessing' }
WasmArchiveDownloader >> archiveName [
	"The name of the file."

	^ self subclassResponsibility
]

{ #category : 'private' }
WasmArchiveDownloader >> check: aFile [

	| found |
	found := (SHA256 hashMessage: (aFile binaryReadStreamDo: [ :stream | stream upToEnd ])) hex.
	found = self checksum ifFalse: [
			self errorClass signal: ('{1} is not the file {2}, or it is damaged: its SHA-256 is {3} instead of {4}.' format: {
						 aFile fullName.
						 self archiveName.
						 found.
						 self checksum }) ]
]

{ #category : 'accessing' }
WasmArchiveDownloader >> checksum [
	"The SHA-256 of the file, in hexadecimal."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
WasmArchiveDownloader >> directory [

	^ directory
]

{ #category : 'accessing' }
WasmArchiveDownloader >> directory: aFile [

	directory := aFile asFileReference
]

{ #category : 'downloading' }
WasmArchiveDownloader >> download [
	"Download the file, check it, install what is in it, and answer what #install: answers."

	| file |
	directory ensureCreateDirectory.
	file := directory / self archiveName.
	^ [
		  self downloadTo: file.
		  self install: file ] ensure: [ file ensureDelete ]
]

{ #category : 'private' }
WasmArchiveDownloader >> downloadTo: aFile [

	[
		ZnClient new
			enforceHttpSuccess: true;
			url: self url;
			downloadTo: aFile ]
		on: Error
		do: [ :error |
				self errorClass signal: ('{1} cannot be downloaded: {2}' format: {
							 self url.
							 error description }) ]
]

{ #category : 'private' }
WasmArchiveDownloader >> errorClass [

	^ WasmError
]

{ #category : 'downloading' }
WasmArchiveDownloader >> install: aFile [
	"Check a file that is already on the disk, and put what is in it in my directory."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
WasmArchiveDownloader >> url [

	^ self subclassResponsibility
]
