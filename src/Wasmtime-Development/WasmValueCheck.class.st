"
I give random values of each type of WIT to the component components/printer.wasm of this repository, and look at two things:

- the component gives each value back, and it is the same as before
- the component prints each value. The command wasmtime gives the same values to the same component, and must get the same text. So a value that Pharo writes and reads with the same mistake is seen too.

Example, with the paths of the component and of the command:

	| check |
	check := WasmValueCheck file: '/path/to/components/printer.wasm'.
	check command: '/path/to/wasmtime'.
	check run: 500.
	check report

Without a command, only the first thing is looked at. The command reads values in a text form with the name WAVE, see WasmWitType>>#writeWaveOf:on:.

Instance variables:
- instance: the component
- file: where it is
- command: the path of the command, or nil
- values: the WasmRandomValues
- count: how many values were given
- problems: a text for each value that is not the same
"
Class {
	#name : 'WasmValueCheck',
	#superclass : 'Object',
	#instVars : [
		'instance',
		'file',
		'command',
		'values',
		'count',
		'problems'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'instance creation' }
WasmValueCheck class >> file: aPath [

	^ self new
		  file: aPath asFileReference;
		  yourself
]

{ #category : 'running' }
WasmValueCheck >> checkValues: someValues [

	| type back |
	type := self valueType.
	count := count + someValues size.
	back := (self functionAt: 'give-back') value: someValues.
	someValues with: back do: [ :given :got | self expect: (type waveOf: given) got: (type waveOf: got) ].
	command ifNotNil: [ self compareWithCommand: someValues ]
]

{ #category : 'accessing' }
WasmValueCheck >> chunkSize [
	"So many values are given in one call. Linux takes at most 128 KiB for one argument of a command."

	^ 200
]

{ #category : 'accessing' }
WasmValueCheck >> command: aPath [

	command := aPath
]

{ #category : 'running' }
WasmValueCheck >> compareWithCommand: someValues [
	"Compare what the component prints, value by value. A quote inside a printed value has a backslash before it, so what is between two values is in none of them."

	| texts expected |
	texts := (self functionAt: 'print') value: someValues.
	expected := (self printedByCommand: someValues) splitOn: '", "'.
	expected size = texts size
		ifTrue: [ expected with: ((self printed: texts) splitOn: '", "') do: [ :one :another | self expect: one got: another ] ]
		ifFalse: [
				problems add: ('The command printed {1} values and not {2}: {3}' format: {
							 expected size.
							 texts size.
							 (expected first truncateWithElipsisTo: 500) }) ]
]

{ #category : 'accessing' }
WasmValueCheck >> count [

	^ count
]

{ #category : 'private' }
WasmValueCheck >> expect: aString got: anotherString [

	aString = anotherString ifFalse: [
			problems add: ('expected {1}, got {2}' format: {
						 aString.
						 anotherString }) ]
]

{ #category : 'initialization' }
WasmValueCheck >> file: aFileReference [

	file := aFileReference
]

{ #category : 'private' }
WasmValueCheck >> functionAt: aName [

	instance ifNil: [ instance := (WasmComponent fromFile: file) instantiate ].
	^ instance at: 'pharo-wasmtime:printer/values' at: aName
]

{ #category : 'initialization' }
WasmValueCheck >> initialize [
	"The same values in each run, so that a problem comes again."

	super initialize.
	values := WasmRandomValues seed: 20261224.
	count := 0.
	problems := OrderedCollection new
]

{ #category : 'private' }
WasmValueCheck >> printed: someStrings [
	"As the command prints them. The component writes ASCII only."

	^ String streamContents: [ :stream |
			  stream << '["'.
			  someStrings
				  do: [ :each |
						  each do: [ :character |
								  ('"\''' includes: character) ifTrue: [ stream << $\ ].
								  stream << character ] ]
				  separatedBy: [ stream << '", "' ].
			  stream << '"]' ]
]

{ #category : 'private' }
WasmValueCheck >> printedByCommand: someValues [

	| call answer |
	call := FileReference newTempFilePrefix: 'values' suffix: '.txt'.
	answer := call withExtension: 'out'.
	^ [
		  call writeStreamDo: [ :stream |
				  stream << 'print('.
				  (WasmWitList of: self valueType) writeWaveOf: someValues on: stream.
				  stream << ')' ].
		  LibC runCommand: ('''{1}'' run --invoke "$(cat ''{2}'')" ''{3}'' > ''{4}'' 2>&1' format: {
					   command.
					   call fullName.
					   file fullName.
					   answer fullName }).
		  answer contents trimRight ] ensure: [
			  call ensureDelete.
			  answer ensureDelete ]
]

{ #category : 'accessing' }
WasmValueCheck >> problems [

	^ problems
]

{ #category : 'reporting' }
WasmValueCheck >> report [

	^ String streamContents: [ :stream |
			  stream
				  << ('{1} values went to a component and back.' format: { count });
				  lf.
			  command ifNotNil: [
					  stream
						  << 'What the component printed was compared with the command wasmtime.';
						  lf ].
			  stream << ('{1} problems' format: { problems size }).
			  problems do: [ :each |
					  stream
						  lf;
						  << each ] ]
]

{ #category : 'running' }
WasmValueCheck >> run [
	"Signal an error when something went wrong."

	self run: 20000.
	problems ifNotEmpty: [ self error: self report ].
	^ self report
]

{ #category : 'running' }
WasmValueCheck >> run: aCount [
	"The number is rounded up to whole chunks."

	(aCount / self chunkSize) ceiling timesRepeat: [
		self checkValues: ((1 to: self chunkSize) collect: [ :index | values valueFor: self valueType ]) ]
]

{ #category : 'accessing' }
WasmValueCheck >> valueType [
	"The variant with a case for each type."

	^ (self functionAt: 'print') type parameterTypes first element
]
