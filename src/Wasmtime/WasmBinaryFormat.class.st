"
I read the first bytes of a native library, to know for which system and which processor it was built, without loading it. I know the three formats: ELF (Linux), Mach-O (macOS), also with several processors in one file, and PE (Windows).

Example:

	(WasmBinaryFormat readFile: '/usr/lib/libwasmtime.so' asFileReference) targets ""#('Linux x64')""

Instance variables:
- header: the first bytes of the file
"
Class {
	#name : 'WasmBinaryFormat',
	#superclass : 'Object',
	#instVars : [
		'header'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'instance creation' }
WasmBinaryFormat class >> on: aByteArray [

	^ self new
		  header: aByteArray;
		  yourself
]

{ #category : 'private' }
WasmBinaryFormat class >> processorNamed: aString [

	(#( 'arm64' 'aarch64' ) includes: aString asLowercase) ifTrue: [ ^ 'arm64' ].
	(#( 'x86_64' 'x64' 'amd64' 'x86-64' ) includes: aString asLowercase) ifTrue: [ ^ 'x64' ].
	^ aString
]

{ #category : 'instance creation' }
WasmBinaryFormat class >> readFile: aFileReference [

	^ self on: (aFileReference binaryReadStreamDo: [ :stream | stream next: 4096 ])
]

{ #category : 'private' }
WasmBinaryFormat class >> systemOf: aPlatform [

	aPlatform isMacOS ifTrue: [ ^ 'macOS' ].
	^ aPlatform isWindows
		  ifTrue: [ 'Windows' ]
		  ifFalse: [ 'Linux' ]
]

{ #category : 'accessing' }
WasmBinaryFormat class >> thisTarget [
	"The system and the processor of this VM, written as #targets writes them."

	| platform |
	platform := OSPlatform current.
	^ '{1} {2}' format: {
			  (self systemOf: platform).
			  (self processorNamed: platform processorArchitecture) }
]

{ #category : 'private' }
WasmBinaryFormat >> elfTargets [

	^ { ('Linux ' , (self processorOf: (self integerAt: 18 size: 2) in: {
			    (62 -> 'x64').
			    (183 -> 'arm64') })) }
]

{ #category : 'initialization' }
WasmBinaryFormat >> header: aByteArray [

	header := aByteArray
]

{ #category : 'private' }
WasmBinaryFormat >> integerAt: anOffset size: aSize [
	"A little-endian number."

	^ (header copyFrom: anOffset + 1 to: anOffset + aSize) reversed asInteger
]

{ #category : 'private' }
WasmBinaryFormat >> machOTargetOf: aProcessorType [

	^ 'macOS ' , (self processorOf: aProcessorType in: {
			   (16r1000007 -> 'x64').
			   (16r100000C -> 'arm64') })
]

{ #category : 'private' }
WasmBinaryFormat >> processorOf: aNumber in: associations [

	^ associations asDictionary at: aNumber ifAbsent: [ 'processor {1}' format: { aNumber } ]
]

{ #category : 'private' }
WasmBinaryFormat >> readTargets [

	(header beginsWith: #[ 16r7F 16r45 16r4C 16r46 ]) ifTrue: [ ^ self elfTargets ].
	(header beginsWith: #[ 16rCF 16rFA 16rED 16rFE ]) ifTrue: [ ^ { (self machOTargetOf: (self integerAt: 4 size: 4)) } ].
	(header beginsWith: #[ 16rCA 16rFE 16rBA 16rBE ]) ifTrue: [ ^ self universalTargets ].
	^ self windowsTargets
]

{ #category : 'accessing' }
WasmBinaryFormat >> targets [
	"What the library was built for, such as #('macOS arm64'). Empty when it is no library, or a damaged one."

	^ [ self readTargets ]
		  on: SubscriptOutOfBounds
		  do: [ #(  ) ]
]

{ #category : 'private' }
WasmBinaryFormat >> universalTargets [
	"A Mach-O file for several processors begins with their list, in big-endian order. Each entry has 20 bytes and begins with the processor."

	^ (1 to: (header copyFrom: 5 to: 8) asInteger) collect: [ :index |
			  | start |
			  start := (index - 1) * 20 + 9.
			  self machOTargetOf: (header copyFrom: start to: start + 3) asInteger ]
]

{ #category : 'private' }
WasmBinaryFormat >> windowsTargets [

	| start |
	(header beginsWith: 'MZ' asByteArray) ifFalse: [ ^ #(  ) ].
	start := self integerAt: 60 size: 4.
	^ { ('Windows ' , (self processorOf: (self integerAt: start + 4 size: 2) in: {
			    (16r8664 -> 'x64').
			    (16rAA64 -> 'arm64') })) }
]
