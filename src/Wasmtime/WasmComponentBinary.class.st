"
I add functions to the binary form of a component: one for each resource that it exports, which drops a resource of this kind.

The C API of Wasmtime can drop a resource only in a way that waits for the component without giving control back to Pharo, and refuses it for a store like ours, which gives control back. A function of the component that gets the resource for good, and drops it, runs as every other function. WasmComponent hides it.

Example:

	| bytes |
	bytes := WasmComponent bytesFromText: '(component (type $r (resource (rep i32))) (export ""thing"" (type $r)))'.
	(WasmComponentBinary addDropsTo: bytes for: #( #( 'thing' ) )) size > bytes size ""true""

A component is a list of sections. Each function, type and instance in it has a number, in the order of the sections, and the new functions need the numbers of what they use. So I read the sections and count. The format is in https://github.com/WebAssembly/component-model/blob/main/design/mvp/Binary.md

Instance variables:
- bytes: the component
- position: the place of the next byte to read
- counts: how many definitions of each sort there are
- exports: the sort and the number of each export, by name
- output: the stream for what I add
"
Class {
	#name : 'WasmComponentBinary',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position',
		'counts',
		'exports',
		'output'
	],
	#category : 'Wasmtime-Modules',
	#package : 'Wasmtime',
	#tag : 'Modules'
}

{ #category : 'converting' }
WasmComponentBinary class >> addDropsTo: aByteArray for: somePaths [
	"The component with one more function for each resource. A path has the names of the interfaces that lead to the resource, and then its own name."

	^ self new
		  bytes: aByteArray;
		  addDropsFor: somePaths
]

{ #category : 'accessing' }
WasmComponentBinary class >> dropNameFor: anInteger [
	"The name of a function that I add. A component made by a tool almost never has such a name."

	^ self dropPrefix , anInteger asString
]

{ #category : 'accessing' }
WasmComponentBinary class >> dropPrefix [

	^ 'pharo-drop-'
]

{ #category : 'converting' }
WasmComponentBinary >> addDropsFor: somePaths [
	"A name that the component has already is not taken again."

	| number |
	self readSections.
	number := 0.
	^ ByteArray streamContents: [ :stream |
			  stream nextPutAll: bytes.
			  output := stream.
			  somePaths select: [ :each | self isReachable: each ] thenDo: [ :path |
					  [
						  number := number + 1.
						  exports includesKey: (self class dropNameFor: number) ] whileTrue.
					  self writeDropOf: path named: (self class dropNameFor: number) ] ]
]

{ #category : 'initialization' }
WasmComponentBinary >> bytes: aByteArray [

	bytes := aByteArray
]

{ #category : 'private' }
WasmComponentBinary >> count: aSort times: aNumber [
	"Each definition takes the next index of its sort. Answer the index of the last one."

	aSort ifNil: [ ^ nil ].
	^ (counts at: aSort put: (counts at: aSort ifAbsent: [ 0 ]) + aNumber) - 1
]

{ #category : 'reading' }
WasmComponentBinary >> definitionsDo: aBlock [
	"A section begins with the number of its definitions, and other lists do the same. The block reads one of them."

	self readNumber timesRepeat: aBlock
]

{ #category : 'testing' }
WasmComponentBinary >> isReachable: aPath [
	"A component can also export only the type of an instance, without an instance. C shows both in the same way. The resources in such a type do not exist."

	^ (exports at: aPath first) key = (aPath size = 1
		   ifTrue: [ #type ]
		   ifFalse: [ #instance ])
]

{ #category : 'reading' }
WasmComponentBinary >> readAlias [

	| sort form |
	sort := self readSort.
	form := self readByte.
	self readNumber.
	form = 2
		ifTrue: [ self readNumber ]
		ifFalse: [ self readName ].
	self count: sort times: 1
]

{ #category : 'reading' }
WasmComponentBinary >> readByte [

	position := position + 1.
	^ bytes at: position - 1
]

{ #category : 'reading' }
WasmComponentBinary >> readCanonicalFunction [
	"The first one makes a function of the component from one of a module. The others go the opposite way, or work on a resource."

	| kind |
	kind := self readByte.
	kind = 0 ifTrue: [
			self readByte.
			self readNumber.
			self readOptions.
			self readNumber.
			^ self count: #function times: 1 ].
	kind = 1 ifTrue: [
			self readByte.
			self readNumber.
			self readOptions.
			^ self count: #coreFunction times: 1 ].
	(kind between: 2 and: 4) ifFalse: [
		WasmModuleError signal: 'This component uses the asynchronous part of the component model, which this library does not support.' ].
	self readNumber.
	self count: #coreFunction times: 1
]

{ #category : 'reading' }
WasmComponentBinary >> readExport [
	"An export has a new index, which everything after it can use."

	| name sort index |
	name := self readExternalName.
	sort := self readSort.
	index := self readNumber.
	self readByte = 1 ifTrue: [ self readExternalType ].
	exports at: name put: sort -> (self count: sort times: 1).
	^ sort -> index
]

{ #category : 'reading' }
WasmComponentBinary >> readExternalName [
	"The first byte says whether attributes follow the name."

	| form name |
	form := self readByte.
	name := self readName.
	form = 2 ifTrue: [
			self definitionsDo: [
					self readByte.
					self readName ] ].
	^ name
]

{ #category : 'reading' }
WasmComponentBinary >> readExternalType [
	"Answer the sort."

	| number |
	number := self readByte.
	(number = 0 or: [ number = 2 ]) ifTrue: [ self readByte ].
	(number = 3 and: [ self readByte = 1 ]) ifTrue: [ ^ #type ].
	self readNumber.
	^ { #module. #function. nil. #type. nil. #instance } at: number + 1
]

{ #category : 'reading' }
WasmComponentBinary >> readImport [

	self readExternalName.
	self count: self readExternalType times: 1
]

{ #category : 'reading' }
WasmComponentBinary >> readName [

	| size |
	size := self readNumber.
	position := position + size.
	^ (bytes copyFrom: position - size to: position - 1) utf8Decoded
]

{ #category : 'reading' }
WasmComponentBinary >> readNumber [
	"Seven bits in each byte, the lowest first. The highest bit says that more follow."

	| byte shift number |
	shift := number := 0.
	[
		byte := self readByte.
		number := number + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte > 127 ] whileTrue.
	^ number
]

{ #category : 'reading' }
WasmComponentBinary >> readOptions [
	"Those from 3 to 5 name a memory or a function."

	self definitionsDo: [ (self readByte between: 3 and: 5) ifTrue: [ self readNumber ] ]
]

{ #category : 'reading' }
WasmComponentBinary >> readSection: aNumber size: aSize [

	aNumber = 5 ifTrue: [ ^ self count: #instance times: self readNumber ].
	aNumber = 6 ifTrue: [ ^ self definitionsDo: [ self readAlias ] ].
	aNumber = 7 ifTrue: [ ^ self count: #type times: self readNumber ].
	aNumber = 8 ifTrue: [ ^ self definitionsDo: [ self readCanonicalFunction ] ].
	aNumber = 10 ifTrue: [ ^ self definitionsDo: [ self readImport ] ].
	aNumber = 11 ifTrue: [ self definitionsDo: [ self readExport ] ]
]

{ #category : 'reading' }
WasmComponentBinary >> readSections [
	"The header has 8 bytes. I only need the sections that define something: how many functions, types and instances there are, and which of them are exported."

	counts := Dictionary new.
	exports := Dictionary new.
	position := 9.
	[ position <= bytes size ] whileTrue: [
			| kind size next |
			kind := self readByte.
			size := self readNumber.
			next := position + size.
			self readSection: kind size: size.
			position := next ]
]

{ #category : 'reading' }
WasmComponentBinary >> readSort [
	"What an alias or an export is about, or nil for what nobody needs. After 0 comes the sort of something of a module."

	| number |
	number := self readByte.
	number = 0 ifTrue: [
			number := self readByte.
			number = 0 ifTrue: [ ^ #coreFunction ].
			^ number = 16r11 ifTrue: [ #module ] ].
	^ { #function. nil. #type. nil. #instance } at: number
]

{ #category : 'writing' }
WasmComponentBinary >> writeAliasOf: aName in: anInstance sort: aNumber as: aSort [
	"Give an index to something that an instance exports."

	self writeSection: 6 with: [
			output
				nextPut: aNumber;
				nextPut: 0.
			self
				writeNumber: anInstance;
				writeName: aName ].
	^ self count: aSort times: 1
]

{ #category : 'writing' }
WasmComponentBinary >> writeDropOf: aPath named: aName [
	"In the text form:
	(core func $drop (canon resource.drop $resource))
	(func (export 'pharo-drop-1') (param 'x' (own $resource)) (canon lift (core func $drop)))"

	| resource drop owned type function |
	resource := self writeTypeOf: aPath.
	self writeSection: 8 with: [
			output nextPut: 3.
			self writeNumber: resource ].
	drop := self count: #coreFunction times: 1.
	self writeSection: 7 with: [
			output nextPut: 16r69.
			self writeNumber: resource ].
	owned := self count: #type times: 1.
	self writeSection: 7 with: [
			output nextPutAll: #[ 16r40 1 ].
			self
				writeName: 'x';
				writeTypeIndex: owned.
			output nextPutAll: #[ 1 0 ] ].
	type := self count: #type times: 1.
	self writeSection: 8 with: [
			output nextPutAll: #[ 0 0 ].
			self writeNumber: drop.
			output nextPut: 0.
			self writeNumber: type ].
	function := self count: #function times: 1.
	self writeSection: 11 with: [
			output nextPut: 0.
			self writeName: aName.
			output nextPut: 1.
			self writeNumber: function.
			output nextPut: 0 ].
	self count: #function times: 1
]

{ #category : 'writing' }
WasmComponentBinary >> writeName: aString [

	| text |
	text := aString utf8Encoded.
	self writeNumber: text size.
	output nextPutAll: text
]

{ #category : 'writing' }
WasmComponentBinary >> writeNumber: anInteger [

	| rest |
	rest := anInteger.
	[ rest > 127 ] whileTrue: [
			output nextPut: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	output nextPut: rest
]

{ #category : 'writing' }
WasmComponentBinary >> writeSection: aNumber with: aBlock [
	"A section with one definition. Its size comes before it, so it is written apart."

	| outer content |
	outer := output.
	content := ByteArray streamContents: [ :stream |
			           output := stream.
			           output nextPut: 1.
			           aBlock value ].
	output := outer.
	output nextPut: aNumber.
	self writeNumber: content size.
	output nextPutAll: content
]

{ #category : 'writing' }
WasmComponentBinary >> writeTypeIndex: anInteger [
	"Where a type can also be a name such as u8, which is a negative number, an index has a bit for the sign."

	| rest |
	rest := anInteger.
	[ rest > 63 ] whileTrue: [
			output nextPut: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	output nextPut: rest
]

{ #category : 'writing' }
WasmComponentBinary >> writeTypeOf: aPath [
	"The index of the resource."

	| instance |
	instance := (exports at: aPath first) value.
	aPath size = 1 ifTrue: [ ^ instance ].
	aPath allButFirst allButLastDo: [ :name |
			instance := self
				            writeAliasOf: name
				            in: instance
				            sort: 5
				            as: #instance ].
	^ self
		  writeAliasOf: aPath last
		  in: instance
		  sort: 3
		  as: #type
]
