"
I run the official tests of the component model, the files .wast of https://github.com/WebAssembly/component-model at one commit. scripts/run_suite.sh gets them and runs me.

Example, for the files of a folder:

	| folder suite |
	folder := FileLocator temp / 'wasm-suite'.
	folder ensureCreateDirectory.
	suite := WasmComponentSuite new.
	suite runFilesIn: folder.
	suite report

The files in a folder named async are left out, because this library does not have the asynchronous part. Some other files need something that it does not have either: see WasmComponentSuite class>>#acceptedFailures.

A file can begin with lines such as ;;! component_model_map = false, which say how it wants its engine.

Instance variables:
- root: the folder of all scripts, or nil
- engines: a WasmEngine for each choice of features
"
Class {
	#name : 'WasmComponentSuite',
	#superclass : 'WasmSuite',
	#instVars : [
		'root',
		'engines'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'accessing' }
WasmComponentSuite class >> acceptedFailures [
	"What does not hold: words that are in the failure, the reason, and how often it happens in each file. When a component cannot be made, this is one failure, and what follows for this component is left out."

	^ {
		  {
			  'component model async feature'.
			  self asynchronousReason.
			  {
				  ('binary/binary.wast' -> 3).
				  ('validation/indicies.wast' -> 2).
				  ('validation/map.wast' -> 1).
				  ('values/post-return.wast' -> 3).
				  ('values/variants.wast' -> 1) } }.
		  {
			  'component model threading feature'.
			  self asynchronousReason.
			  { ('validation/indicies.wast' -> 1) } }.
		  {
			  'fixed-length lists feature'.
			  (self missingReasonFor: 'lists with a fixed length').
			  {
				  ('binary/binary.wast' -> 1).
				  ('validation/max-value-size.wast' -> 1) } }.
		  {
			  '`cm64` feature'.
			  (self missingReasonFor: 'components with 64-bit memories').
			  { ('values/transcode-memory64.wast' -> 2) } } }
]

{ #category : 'accessing' }
WasmComponentSuite class >> address [

	^ 'https://github.com/WebAssembly/component-model.git'
]

{ #category : 'accessing' }
WasmComponentSuite class >> asynchronousReason [

	^ 'needs the asynchronous part of the component model, which this library does not have'
]

{ #category : 'accessing' }
WasmComponentSuite class >> commandDifferences [
	"The files that pass here and fail in the command wasmtime."

	^ #(  )
]

{ #category : 'accessing' }
WasmComponentSuite class >> commit [

	^ '5a1a972d35f3583bc818577cf787ecf21f8bc0a2'
]

{ #category : 'accessing' }
WasmComponentSuite class >> features [
	"What all files need, and Wasmtime has off."

	^ #( componentAccessors componentCanonicalNames componentImplements )
]

{ #category : 'accessing' }
WasmComponentSuite class >> folder [

	^ 'test'
]

{ #category : 'accessing' }
WasmComponentSuite class >> missingReasonFor: aString [

	^ 'needs ' , aString , ', which Wasmtime has off and its C API cannot turn on'
]

{ #category : 'private' }
WasmComponentSuite >> acceptedFor: aScriptName [
	"The words of the failures of a script, each with how often they come."

	^ self class acceptedFailures flatCollect: [ :each |
		  each last select: [ :file | file key = aScriptName ] thenCollect: [ :file | each first -> file value ] ]
]

{ #category : 'comparing' }
WasmComponentSuite >> commandOptionsFor: aFile [
	"The command has the asynchronous part of the component model on."

	^ (self commandOptionsWith: (self featuresFor: aFile)) , ' -W component-model-async=n'
]

{ #category : 'running' }
WasmComponentSuite >> engineFor: aFile [

	| features |
	features := self featuresFor: aFile.
	^ engines at: features ifAbsentPut: [
			  WasmEngine configuredWith: [ :configuration |
					  features do: [ :each |
							  each value
								  ifTrue: [ configuration enable: each key ]
								  ifFalse: [ configuration disable: each key ] ] ] ]
]

{ #category : 'private' }
WasmComponentSuite >> featureNamed: aString [
	"The files write a name as the command wasmtime, but with another hyphen."

	^ self class commandFeatures keyAtValue: (aString copyReplaceAll: '_' with: '-') ifAbsent: [ nil ]
]

{ #category : 'accessing' }
WasmComponentSuite >> featuresFor: aFile [
	"The features of WasmConfiguration class>>#features that are chosen for a file, each with true or false. A line can also name something that this library cannot choose."

	| features |
	features := OrderedDictionary new.
	self class features do: [ :each | features at: each put: true ].
	aFile contents linesDo: [ :line |
			(line beginsWith: ';;! ') ifTrue: [
					| words |
					words := (line allButFirst: 4) substrings: ' ='.
					(self featureNamed: words first) ifNotNil: [ :feature | features at: feature put: words last = 'true' ] ] ].
	disabledFeatures do: [ :each | features at: each put: false ].
	^ features associations
]

{ #category : 'accessing' }
WasmComponentSuite >> filesIn: aFolder [
	"Also those in the folders, but for the asynchronous ones."

	^ (aFolder asFileReference allFiles select: [ :each | each extension = 'wast' and: [ each parent basename ~= 'async' ] ])
		  sorted: #pathString ascending
]

{ #category : 'initialization' }
WasmComponentSuite >> initialize [

	super initialize.
	engines := Dictionary new
]

{ #category : 'testing' }
WasmComponentSuite >> isPassed [
	"Whether each script fails as often as WasmComponentSuite class>>#acceptedFailures says, for the same reasons, and in no other way."

	^ scripts allSatisfy: [ :script |
			  | accepted |
			  accepted := self acceptedFor: script name.
			  script failures size = (accepted sumNumbers: [ :each | each value ]) and: [
				  accepted allSatisfy: [ :each | (script failures count: [ :failure | failure includesSubstring: each key ]) = each value ] ] ]
]

{ #category : 'accessing' }
WasmComponentSuite >> knownFailures [
	"The failures of my scripts that WasmComponentSuite class>>#acceptedFailures has."

	^ scripts flatCollect: [ :script |
			  | accepted |
			  accepted := self acceptedFor: script name.
			  script failures select: [ :failure | accepted anySatisfy: [ :each | failure includesSubstring: each key ] ] ]
]

{ #category : 'testing' }
WasmComponentSuite >> mayDiffer: aScriptName [

	^ (super mayDiffer: aScriptName) or: [ self class commandDifferences includes: aScriptName ]
]

{ #category : 'running' }
WasmComponentSuite >> nameOf: aFile [
	"With its folder: two folders can have a file with the same name."

	^ root ifNil: [ super nameOf: aFile ] ifNotNil: [ (aFile relativeTo: root) pathString ]
]

{ #category : 'running' }
WasmComponentSuite >> runFilesIn: aFolder [

	root := aFolder asFileReference.
	super runFilesIn: aFolder
]

{ #category : 'running' }
WasmComponentSuite >> scriptClass [

	^ WasmComponentScript
]
