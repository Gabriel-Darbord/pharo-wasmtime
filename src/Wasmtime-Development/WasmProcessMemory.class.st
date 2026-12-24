"
I say how much memory the process of the VM has, as macOS or Linux sees it: the memory of Wasmtime is not in the image, so the VM cannot count it.

Example:

	WasmProcessMemory new residentBytes
"
Class {
	#name : 'WasmProcessMemory',
	#superclass : 'Object',
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'accessing' }
WasmProcessMemory >> pageSize [

	^ (LibC resultOfCommand: 'getconf PAGESIZE') trimBoth asInteger
]

{ #category : 'accessing' }
WasmProcessMemory >> residentBytes [
	"Linux says it in a file, macOS through the command ps."

	| file |
	file := '/proc/self/statm' asFileReference.
	^ file exists
		  ifTrue: [ (file readStreamDo: [ :stream | (stream upToEnd substrings at: 2) asInteger ]) * self pageSize ]
		  ifFalse: [ (LibC resultOfCommand: 'ps -o rss= -p $PPID') trimBoth asInteger * 1024 ]
]
