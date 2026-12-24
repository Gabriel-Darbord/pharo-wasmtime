"
I run the examples in the class comments: each group of lines that begin with a tab. Example:

	WasmCommentTest run: #testEachExampleRuns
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

	^ #( 'Wasmtime' 'Wasmtime-Examples' 'Wasmtime-Development' 'Wasmtime-Tests' ) flatCollect: [ :name |
		  (PackageOrganizer default packageNamed: name) definedClasses ]
]

{ #category : 'private' }
WasmCommentTest >> classesToRun [
	"The examples of the others need a file that is not everywhere, the network, or a long time."

	^ (PackageOrganizer default packageNamed: 'Wasmtime') definedClasses copyWithoutAll: {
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
	current := nil.
	aClass comment linesDo: [ :line |
			(line beginsWith: String tab)
				ifTrue: [
						current ifNil: [
								current := OrderedCollection new.
								examples add: current ].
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
	self classesToRun do: [ :each |
			(self examplesOf: each) do: [ :example |
					[ self class compiler evaluate: example ]
						on: Error
						do: [ :error | failures add: each name -> error messageText ] ] ].
	self assertEmpty: failures
]
