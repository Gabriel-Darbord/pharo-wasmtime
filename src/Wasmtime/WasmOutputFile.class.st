"
I am the file where Wasmtime writes what a component prints. Wasmtime could call Pharo instead, but it would do so from another thread, which the VM does not survive.

I take the name of the file away as soon as it is open on both sides. So nobody else finds it, and the system removes it when the last side closes it.

Example:

	| target file |
	target := WriteStream on: ByteArray new.
	file := WasmOutputFile to: target opening: [ :name | (File named: name) writeStream nextPutAll: #[ 1 2 3 ]; close. true ].
	file copyWith: [ :size | size ].
	file close.
	target contents ""#[ 1 2 3 ]""

Instance variables:
- reader: a stream on the file, which goes on when more is written
- target: the binary stream that gets what is written
"
Class {
	#name : 'WasmOutputFile',
	#superclass : 'Object',
	#instVars : [
		'reader',
		'target'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'instance creation' }
WasmOutputFile class >> to: aBinaryStream opening: aBlock [
	"The block gets the name of a file, makes this file for the other side, and answers whether this worked."

	^ self new
		  target: aBinaryStream opening: aBlock;
		  yourself
]

{ #category : 'releasing' }
WasmOutputFile >> close [

	reader close
]

{ #category : 'running' }
WasmOutputFile >> copyWith: aBlock [
	"Copy what is new. The block gets the size of each piece before, and can signal an error for it."

	| piece |
	[ (piece := reader next: self pieceSize) isEmpty ] whileFalse: [
			aBlock value: piece size.
			target nextPutAll: piece ]
]

{ #category : 'private' }
WasmOutputFile >> pieceSize [

	^ 65536
]

{ #category : 'initialization' }
WasmOutputFile >> target: aBinaryStream opening: aBlock [

	| file |
	target := aBinaryStream.
	file := (FileLocator temp / ('wasmtime-' , UUID new asString)) asFileReference.
	reader := [
		          (aBlock value: file fullName) ifFalse: [
			          WasmError signal: ('The file {1} for the output cannot be made.' format: { file fullName }) ].
		          (File named: file fullName) readStream ] ensure: [ file ensureDelete ]
]
