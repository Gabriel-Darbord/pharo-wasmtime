"
I run the official WebAssembly test suite, the files .wast of https://github.com/WebAssembly/testsuite at one commit. The files are not in this repository: scripts/run_suite.sh gets them and runs me.

Example, for the files of a folder:

	| folder suite |
	folder := FileLocator temp / 'wasm-suite'.
	folder ensureCreateDirectory.
	suite := WasmSuite new.
	suite runFilesIn: folder.
	suite report

The command wasmtime can run the same files with the same settings: see #compareWith:in:. Four assertions do not hold with this version of Wasmtime: see WasmSuite class>>#acceptedTexts.

Instance variables:
- scripts: the scripts that were run
- engine: the WasmEngine of all scripts
- disabledFeatures: names of WasmConfiguration class>>#features, to see what the suite needs
"
Class {
	#name : 'WasmSuite',
	#superclass : 'Object',
	#instVars : [
		'scripts',
		'engine',
		'disabledFeatures'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'accessing' }
WasmSuite class >> acceptedTexts [
	"The assertions about malformed text that do not hold with Wasmtime 52.0.1, as file and line. Its parser accepts an import after a tag, and two underscores in a row in the number of a character. The command 'wasmtime compile' accepts these four texts too. The command 'wasmtime wast' says that they pass, because it does not look at the text: it takes each text for a component, and refuses all of them, a correct one too."

	^ #( 'imports.wast:744' 'imports.wast:748' 'imports.wast:752' 'utf8-invalid-encoding.wast:211' )
]

{ #category : 'accessing' }
WasmSuite class >> address [
	"The repository that has the files."

	^ 'https://github.com/WebAssembly/testsuite.git'
]

{ #category : 'running' }
WasmSuite class >> checkFolder: aFolder command: aCommand [
	"Run the scripts of a folder, and compare with the command wasmtime when there is one. Answer the report. An unexpected result is an error, so that a script of the shell sees it."

	| suite |
	suite := self new.
	suite runFilesIn: aFolder.
	suite isPassed ifFalse: [ self error: suite report ].
	aCommand isEmptyOrNil ifTrue: [ ^ suite report ].
	(suite isSameAs: aCommand in: aFolder) ifFalse: [
		self error: 'These scripts differ from the command: ' , (', ' join: (suite compareWith: aCommand in: aFolder)) ].
	^ suite report , 'The command wasmtime gives the same result, but for the known failures.'
]

{ #category : 'accessing' }
WasmSuite class >> commandFeatures [
	"How the command wasmtime names the features of WasmConfiguration class>>#features."

	^ {
		  (#bulkMemory -> 'bulk-memory').
		  (#componentAccessors -> 'component-model-accessors').
		  (#componentCanonicalNames -> 'component-model-canonical-names').
		  (#componentImplements -> 'component-model-implements').
		  (#componentMaps -> 'component-model-map').
		  (#customPageSizes -> 'custom-page-sizes').
		  (#exceptions -> 'exceptions').
		  (#functionReferences -> 'function-references').
		  (#garbageCollection -> 'gc').
		  (#memory64 -> 'memory64').
		  (#multipleMemories -> 'multi-memory').
		  (#multipleValues -> 'multi-value').
		  (#referenceTypes -> 'reference-types').
		  (#relaxedSimd -> 'relaxed-simd').
		  (#relaxedSimdDeterministic -> 'relaxed-simd-deterministic').
		  (#simd -> 'simd').
		  (#tailCalls -> 'tail-call').
		  (#threads -> 'threads').
		  (#wideArithmetic -> 'wide-arithmetic') } asDictionary
]

{ #category : 'accessing' }
WasmSuite class >> commit [
	"The commit of https://github.com/WebAssembly/testsuite that must pass."

	^ '8e2554a5363cfc97c12b99604cde12bd04c4e11c'
]

{ #category : 'accessing' }
WasmSuite class >> folder [
	"Where the files are in the repository."

	^ '.'
]

{ #category : 'accessing' }
WasmSuite class >> source [
	"The repository, the commit and the folder, for scripts/run_suite.sh."

	^ ' ' join: {
			  self address.
			  self commit.
			  self folder }
]

{ #category : 'accessing' }
WasmSuite >> assertionCount [

	^ scripts sumNumbers: [ :each | each assertionCount ]
]

{ #category : 'comparing' }
WasmSuite >> commandOptions [
	"The settings of my engine, for the command wasmtime."

	^ self commandOptionsWith: (disabledFeatures collect: [ :each | each -> false ])
]

{ #category : 'comparing' }
WasmSuite >> commandOptionsFor: aFile [

	^ self commandOptions
]

{ #category : 'comparing' }
WasmSuite >> commandOptionsWith: someFeatures [
	"The command counts instructions and finds traps without signals, as this library always does. The words of its own errors are not those of the suite, so it ignores them."

	^ String streamContents: [ :stream |
			  stream << '--ignore-error-messages -O signals-based-traps=n -W fuel=18446744073709551615 -W max-wasm-stack='
			  << WasmConfiguration new stackSize asString.
			  someFeatures do: [ :each |
					  stream << ' -W ' << (self class commandFeatures at: each key) << (each value
						   ifTrue: [ '=y' ]
						   ifFalse: [ '=n' ]) ] ]
]

{ #category : 'comparing' }
WasmSuite >> compareWith: aCommand in: aFolder [
	"Run each of my scripts with the command wasmtime. Answer the names of those that pass in one of both and fail in the other. The command stops a script at its first failure, so whole scripts are compared."

	^ scripts
		  reject: [ :each |
				  | file line |
				  file := aFolder asFileReference resolve: each name.
				  line := '''{1}'' wast {2} ''{3}'' > /dev/null 2>&1' format: {
						          aCommand.
						          (self commandOptionsFor: file).
						          file fullName }.
				  (LibC runCommand: line) isZero = each isPassed ]
		  thenCollect: [ :each | each name ]
]

{ #category : 'accessing' }
WasmSuite >> disable: aFeature [
	"Run without one of WasmConfiguration class>>#features. The scripts that need it fail then, here and in the command."

	disabledFeatures := disabledFeatures copyWith: aFeature
]

{ #category : 'accessing' }
WasmSuite >> engine [

	^ engine ifNil: [
		  engine := WasmEngine configuredWith: [ :configuration | disabledFeatures do: [ :each | configuration disable: each ] ] ]
]

{ #category : 'running' }
WasmSuite >> engineFor: aFile [

	^ self engine
]

{ #category : 'accessing' }
WasmSuite >> failedScripts [

	^ scripts reject: [ :each | each isPassed ]
]

{ #category : 'accessing' }
WasmSuite >> filesIn: aFolder [
	"The scripts at the top level. Those in the folder proposals are not part of WebAssembly yet."

	^ (aFolder asFileReference files select: [ :each | each extension = 'wast' ]) sorted: #basename ascending
]

{ #category : 'initialization' }
WasmSuite >> initialize [

	super initialize.
	scripts := OrderedCollection new.
	disabledFeatures := #(  )
]

{ #category : 'testing' }
WasmSuite >> isPassed [
	"Whether the assertions that fail are the known ones, all of them and no other."

	^ (scripts flatCollect: [ :each | each failedLines ] as: Array) sorted = self knownFailures sorted
]

{ #category : 'testing' }
WasmSuite >> isSameAs: aCommand in: aFolder [
	"Whether the command wasmtime passes and fails the same scripts, but for those that are known to differ."

	^ (self compareWith: aCommand in: aFolder) allSatisfy: [ :each | self mayDiffer: each ]
]

{ #category : 'accessing' }
WasmSuite >> knownFailures [
	"Those of WasmSuite class>>#acceptedTexts that are in one of my scripts."

	^ self class acceptedTexts select: [ :each | scripts anySatisfy: [ :script | each beginsWith: script name , ':' ] ]
]

{ #category : 'testing' }
WasmSuite >> mayDiffer: aScriptName [
	"A script with an accepted text: WasmSuite class>>#acceptedTexts says why."

	^ self knownFailures anySatisfy: [ :each | each beginsWith: aScriptName , ':' ]
]

{ #category : 'running' }
WasmSuite >> nameOf: aFile [

	^ aFile basename
]

{ #category : 'accessing' }
WasmSuite >> report [
	"What was run, and each failure."

	| counts |
	counts := Bag new.
	scripts do: [ :each | counts addAll: each counts ].
	^ String streamContents: [ :stream |
			  stream << ('{1} files, {2} assertions, {3} failures in {4} files, {5} of them known' format: {
					   scripts size.
					   self assertionCount.
					   (scripts sumNumbers: [ :each | each failures size ]).
					   self failedScripts size.
					   self knownFailures size }).
			  stream lf.
			  counts asSet sorted do: [ :each |
					  stream
						  << ('  {1}: {2}' format: {
										   each.
										   (counts occurrencesOf: each) });
						  lf ].
			  self failedScripts do: [ :script |
					  script failures do: [ :each |
							  stream
								  << each;
								  lf ] ] ]
]

{ #category : 'running' }
WasmSuite >> runFile: aFile [

	| folder script |
	folder := (FileLocator temp / ('wasm-suite-' , UUID new asString)) asFileReference ensureCreateDirectory.
	[
		script := self scriptClass fromFile: aFile in: folder.
		script
			name: (self nameOf: aFile);
			engine: (self engineFor: aFile);
			run ] ensure: [ folder deleteAll ].
	scripts add: script.
	^ script
]

{ #category : 'running' }
WasmSuite >> runFilesIn: aFolder [

	(self filesIn: aFolder) do: [ :each | self runFile: each ]
]

{ #category : 'running' }
WasmSuite >> scriptClass [

	^ WasmScript
]

{ #category : 'accessing' }
WasmSuite >> scripts [

	^ scripts
]
