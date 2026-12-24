"
I am a folder of the computer that a WASI program can use, with the path that it has for the program. The program reaches what is in the folder, and nothing above it: neither with '..' nor through a symbolic link.

I am made by WasmProgram. Example:

	(WasmProgram new readFolder: FileLocator temp asFileReference as: '/data') folders first

Instance variables:
- folder: a FileReference
- path: what the program calls it
- isWritable: whether the program can change, create and delete files
"
Class {
	#name : 'WasmFolder',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'path',
		'isWritable'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'instance creation' }
WasmFolder class >> folder: aFileReference path: aString isWritable: aBoolean [

	^ self new
		  folder: aFileReference path: aString isWritable: aBoolean;
		  yourself
]

{ #category : 'initialization' }
WasmFolder >> folder: aFileReference path: aString isWritable: aBoolean [

	folder := aFileReference asFileReference.
	path := aString.
	isWritable := aBoolean
]

{ #category : 'private' }
WasmFolder >> openIn: aNativeConfiguration library: aLibrary [
	"C opens the folder now, and says only that it cannot."

	aLibrary withCString: folder fullName do: [ :hostPath |
			aLibrary withCString: path do: [ :programPath |
					(aLibrary test: #wasi_config_preopen_dir with: {
							 aNativeConfiguration.
							 hostPath.
							 programPath.
							 isWritable asBit }) ifFalse: [ WasmError signal: ('The folder {1} cannot be opened.' format: { folder fullName }) ] ] ]
]

{ #category : 'printing' }
WasmFolder >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << folder fullName << ' as ' << path.
	isWritable ifTrue: [ aStream << ', writable' ].
	aStream << ')'
]
