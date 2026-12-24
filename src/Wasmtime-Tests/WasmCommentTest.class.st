"
I run the examples in the class comments: each group of lines that begin with a tab. Example:

	WasmCommentTest run: #testEachClassHasAComment
"
Class {
	#name : 'WasmCommentTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Support',
	#package : 'Wasmtime-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
WasmCommentTest >> classes [

	^ #( 'Wasmtime' ) flatCollect: [ :name | (PackageOrganizer default packageNamed: name) definedClasses ]
]

{ #category : 'private' }
WasmCommentTest >> classesWithoutARun [
	"Their examples need a file that is not everywhere, or the network."

	^ {
		  WasmBinaryFormat.
		  WasmDownloader.
		  WasmLibrary.
		  WasmWrongArchitectureError.
		  WasmWrongVersionError }
]

{ #category : 'private' }
WasmCommentTest >> examplesOf: aClass [

	| examples current |
	examples := OrderedCollection new.
	aClass comment linesDo: [ :line |
			(line beginsWith: String tab)
				ifTrue: [
						current ifNil: [ current := examples add: OrderedCollection new ].
						current add: line ]
				ifFalse: [ line ifNotEmpty: [ current := nil ] ] ].
	^ examples collect: [ :lines | String cr join: lines ]
]

{ #category : 'tests' }
WasmCommentTest >> testEachClassHasAnExample [

	self assertEmpty: (self classes select: [ :each | (self examplesOf: each) isEmpty ])
]

{ #category : 'tests' }
WasmCommentTest >> testEachExampleRuns [

	| failures |
	self needLibrary.
	failures := OrderedCollection new.
	(self classes copyWithoutAll: self classesWithoutARun) do: [ :each |
			(self examplesOf: each) do: [ :example |
					[ self class compiler evaluate: example ]
						on: Error
						do: [ :error | failures add: each name -> error messageText ] ] ].
	self assertEmpty: failures
]
