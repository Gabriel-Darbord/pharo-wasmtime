"
I run the examples in README.md and in the pages of docs/, which I read from the checkout. When an example ends with a comment, this comment is an expression, and the example must answer an equal object. Example:

	WasmDocumentationTest run: #testExamples
"
Class {
	#name : 'WasmDocumentationTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Support',
	#package : 'Wasmtime-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
WasmDocumentationTest >> canRun: anExample [
	"Some need a file of the reader, the network, or a long time."

	^ #( 'Metacello' '/path/to/' ' download' 'WasmBenchmark' ) noneSatisfy: [ :each | anExample includesSubstring: each ]
]

{ #category : 'private' }
WasmDocumentationTest >> examplesIn: aFile [

	| examples current |
	examples := OrderedCollection new.
	aFile contents linesDo: [ :line |
			line = '```smalltalk'
				ifTrue: [ current := OrderedCollection new ]
				ifFalse: [
						line = '```'
							ifTrue: [
									current ifNotNil: [ :lines | examples add: (String lf join: lines) ].
									current := nil ]
							ifFalse: [ current ifNotNil: [ :lines | lines add: line ] ] ] ].
	^ examples
]

{ #category : 'private' }
WasmDocumentationTest >> failureOf: anExample [
	"Nil when all is well."

	| answer expected |
	answer := [ self class compiler evaluate: anExample ]
		          on: Error
		          do: [ :error | ^ error description ].
	anExample last = $" ifFalse: [ ^ nil ].
	expected := self class compiler evaluate: (anExample allButLast copyAfterLast: $").
	^ answer = expected ifFalse: [ 'It answers ' , answer printString ]
]

{ #category : 'private' }
WasmDocumentationTest >> pages [

	^ (self needRepositoryFile: 'docs') files , { (self needRepositoryFile: 'README.md') } select: [ :each | each extension = 'md' ]
]

{ #category : 'private' }
WasmDocumentationTest >> runExamplesThat: aBlock [

	| count failures |
	count := 0.
	failures := OrderedCollection new.
	self pages do: [ :page |
			(self examplesIn: page) select: [ :example | (self canRun: example) and: [ aBlock value: example ] ] thenDo: [ :example |
					count := count + 1.
					(self failureOf: example) ifNotNil: [ :text | failures add: page basename -> (example -> text) ] ] ].
	self assertEmpty: failures.
	self assert: count > 0
]

{ #category : 'tests' }
WasmDocumentationTest >> testExamples [

	self needLibrary.
	self runExamplesThat: [ :example | (self usesPublishedModule: example) not ]
]

{ #category : 'tests' }
WasmDocumentationTest >> testExamplesWithPublishedModules [

	self timeLimit: 2 minutes.
	self needLibrary.
	WasmPublishedModule subclasses do: [ :each | self needModuleOf: each ].
	self runExamplesThat: [ :example | self usesPublishedModule: example ]
]

{ #category : 'tests' }
WasmDocumentationTest >> testLinks [
	"Each page that another one names is there."

	self pages do: [ :page |
			(page contents allRegexMatches: '\]\([^):]+\)') do: [ :match |
					| link |
					link := match copyFrom: 3 to: match size - 1.
					self assert: (page parent resolve: link) exists description: ('{1} names {2}' format: {
								 page basename.
								 link }) ] ]
]

{ #category : 'private' }
WasmDocumentationTest >> usesPublishedModule: anExample [

	^ WasmPublishedModule subclasses anySatisfy: [ :each | anExample includesSubstring: each name ]
]
