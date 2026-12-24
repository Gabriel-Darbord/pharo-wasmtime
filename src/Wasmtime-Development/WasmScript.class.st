"
I run one script of the WebAssembly test suite. A script makes modules, calls them, and says what must come out.

wasm-tools translates the script from its text, a file .wast, to JSON and to one file for each module. Example:

	| folder script |
	folder := FileLocator temp / 'wasm-script'.
	(folder ensureCreateDirectory / 'one.wast') writeStreamDo: [ :stream |
		stream << '(module (func (export ""one"") (result i32) i32.const 1)) (assert_return (invoke ""one"") (i32.const 1))' ].
	script := WasmScript fromFile: folder / 'one.wast' in: folder.
	script run.
	script failures ""an empty collection""

Some assertions say that a module is wrong, in its text or in its binary form. It must then be refused with a WasmModuleError. I do not compare the reason: each WebAssembly engine has its own words for it. For a trap, I compare its code.

Instance variables:
- name: the name of the file
- commands: the dictionaries of the JSON
- folder: where the modules are
- engine: the WasmEngine of all modules
- store: the WasmStore of all instances
- instances: the instances that have a name
- definitions: the modules that have a name, to be instantiated later
- spectest: what each script can import from the module spectest
- converter: an instance that turns an externref into an anyref and back
- current: the last instance
- failures: a text for each command that went wrong
- counts: how many commands of each kind were run
"
Class {
	#name : 'WasmScript',
	#superclass : 'Object',
	#instVars : [
		'name',
		'commands',
		'folder',
		'engine',
		'store',
		'instances',
		'definitions',
		'spectest',
		'converter',
		'current',
		'failures',
		'counts'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'instance creation' }
WasmScript class >> fromFile: aFile in: aFolder [
	"Translate a file .wast. The folder gets the modules."

	| file |
	file := aFile asFileReference.
	^ self
		  name: file basename
		  commands: ((WasmTools new scriptFrom: file in: aFolder asFileReference) at: 'commands')
		  in: aFolder asFileReference
]

{ #category : 'accessing' }
WasmScript class >> handlers [
	"The method for each kind of command."

	^ {
		  ('module' -> #runModule:).
		  ('module_definition' -> #runDefinition:).
		  ('module_instance' -> #runInstance:).
		  ('register' -> #runRegister:).
		  ('action' -> #act:).
		  ('assert_return' -> #assertReturn:).
		  ('assert_trap' -> #assertTrap:).
		  ('assert_exhaustion' -> #assertTrap:).
		  ('assert_exception' -> #assertException:).
		  ('assert_uninstantiable' -> #assertUninstantiable:).
		  ('assert_invalid' -> #assertInvalid:).
		  ('assert_malformed' -> #assertInvalid:).
		  ('assert_unlinkable' -> #assertUnlinkable:) } asDictionary
]

{ #category : 'instance creation' }
WasmScript class >> name: aString commands: aCollection in: aFolder [

	^ self new
		  name: aString commands: aCollection in: aFolder;
		  yourself
]

{ #category : 'accessing' }
WasmScript class >> trapCodes [
	"The codes of WasmTrap that each text of the suite allows. The suite gives a null function two names."

	^ {
		  ('unreachable' -> #( unreachable )).
		  ('integer divide by zero' -> #( integerDivisionByZero )).
		  ('integer overflow' -> #( integerOverflow )).
		  ('invalid conversion to integer' -> #( badConversionToInteger )).
		  ('out of bounds memory access' -> #( memoryOutOfBounds )).
		  ('out of bounds table access' -> #( tableOutOfBounds )).
		  ('undefined element' -> #( tableOutOfBounds )).
		  ('uninitialized element' -> #( indirectCallToNull )).
		  ('uninitialized element 2' -> #( indirectCallToNull )).
		  ('indirect call type mismatch' -> #( badSignature )).
		  ('null function reference' -> #( nullReference indirectCallToNull )).
		  ('null reference' -> #( nullReference )).
		  ('null array reference' -> #( nullReference )).
		  ('null structure reference' -> #( nullReference )).
		  ('null i31 reference' -> #( nullReference )).
		  ('out of bounds array access' -> #( arrayOutOfBounds )).
		  ('cast failure' -> #( castFailure )).
		  ('call stack exhausted' -> #( stackOverflow )) } asDictionary
]

{ #category : 'commands' }
WasmScript >> act: aDictionary [
	"Call a function or read a global. Answer an array of the results."

	| action extern |
	action := aDictionary at: 'action'.
	extern := (self instanceNamed: (action at: 'module' ifAbsent: [ nil ])) at: (action at: 'field').
	(action at: 'type') = 'get' ifTrue: [ ^ { (self bitsOf: extern) } ].
	^ (WasmScriptCall
		   function: extern
		   arguments: ((action at: 'args') collect: [ :each | (WasmScriptValue from: each) objectIn: self ])) run
]

{ #category : 'commands' }
WasmScript >> assertException: aDictionary [

	self should: [ self act: aDictionary ] signal: WasmUncaughtException
]

{ #category : 'commands' }
WasmScript >> assertInvalid: aDictionary [

	self should: [ self newModule: aDictionary ] signal: WasmModuleError
]

{ #category : 'commands' }
WasmScript >> assertReturn: aDictionary [

	| results expected |
	results := self act: aDictionary.
	expected := (aDictionary at: 'expected') collect: [ :each | self expectedFrom: each ].
	(results size = expected size and: [
		 (1 to: results size) allSatisfy: [ :index | (expected at: index) matches: (results at: index) in: self ] ]) ifFalse: [
			self fail: ('expected {1}, got {2}' format: {
						 expected asArray.
						 results }) ]
]

{ #category : 'commands' }
WasmScript >> assertTrap: aDictionary [

	self shouldTrap: [ self act: aDictionary ] as: aDictionary
]

{ #category : 'commands' }
WasmScript >> assertUninstantiable: aDictionary [

	| module |
	module := self newModule: aDictionary.
	self shouldTrap: [ self instantiate: module ] as: aDictionary
]

{ #category : 'commands' }
WasmScript >> assertUnlinkable: aDictionary [

	| module |
	module := self newModule: aDictionary.
	self should: [ self instantiate: module ] signal: WasmLinkError
]

{ #category : 'accessing' }
WasmScript >> assertionCount [

	^ counts count: [ :type | type beginsWith: 'assert' ]
]

{ #category : 'private' }
WasmScript >> bitsOf: aGlobal [
	"The value, and for a float the integer with the same bits: a Float of Pharo cannot hold every NaN."

	^ aGlobal valueFrom: [ :address |
			  (WasmScriptFunctionType new
				   read: 1
				   valuesAt: address
				   offset: 0
				   in: store) first ]
]

{ #category : 'private' }
WasmScript >> blockWith: aNumber [

	^ {
		  [ ].
		  [ :first |  ].
		  [ :first :second |  ] } at: aNumber + 1
]

{ #category : 'references' }
WasmScript >> converter [

	^ converter ifNil: [
			  converter := (WasmModule
				                fromText: '(module
	(func (export "wrap") (param externref) (result anyref) (any.convert_extern (local.get 0)))
	(func (export "unwrap") (param anyref) (result externref) (extern.convert_any (local.get 0))))'
				                engine: self engine) instantiateIn: store ]
]

{ #category : 'accessing' }
WasmScript >> counts [
	"How many commands of each kind."

	^ counts
]

{ #category : 'accessing' }
WasmScript >> engine [

	^ engine ifNil: [ engine := WasmEngine default ]
]

{ #category : 'accessing' }
WasmScript >> engine: anEngine [

	engine := anEngine
]

{ #category : 'private' }
WasmScript >> expectedFrom: aDictionary [

	^ WasmScriptValue from: aDictionary
]

{ #category : 'modules' }
WasmScript >> externFor: anImport [

	anImport moduleName = 'spectest' ifTrue: [ ^ spectest at: anImport name ifAbsent: [ nil ] ].
	^ (instances at: anImport moduleName ifAbsent: [ ^ nil ]) at: anImport name ifAbsent: [ nil ]
]

{ #category : 'private' }
WasmScript >> fail: aString [

	WasmScriptFailure signal: aString
]

{ #category : 'accessing' }
WasmScript >> failedLines [
	"Where the failures are, each as file and line."

	^ failures collect: [ :each | ':' join: ((each splitOn: $:) first: 2) ] as: Array
]

{ #category : 'accessing' }
WasmScript >> failures [

	^ failures
]

{ #category : 'modules' }
WasmScript >> instanceNamed: aName [

	^ aName ifNil: [ current ] ifNotNil: [ instances at: aName ]
]

{ #category : 'modules' }
WasmScript >> instantiate: aModule [
	"The module gets all that was registered under the names that it asks for."

	| given |
	given := WasmImports in: store.
	aModule imports do: [ :import |
		(self externFor: import) ifNotNil: [ :extern | given at: import moduleName at: import name put: extern ] ].
	^ given instantiate: aModule
]

{ #category : 'testing' }
WasmScript >> isPassed [

	^ failures isEmpty
]

{ #category : 'modules' }
WasmScript >> keep: anInstance as: aName [

	current := anInstance.
	aName ifNotNil: [ instances at: aName put: anInstance ]
]

{ #category : 'accessing' }
WasmScript >> name [

	^ name
]

{ #category : 'accessing' }
WasmScript >> name: aString [

	name := aString
]

{ #category : 'initialization' }
WasmScript >> name: aString commands: aCollection in: aFolder [

	name := aString.
	commands := aCollection.
	folder := aFolder
]

{ #category : 'modules' }
WasmScript >> newModule: aDictionary [
	"Wasmtime translates a text that says how a module is malformed, and it must refuse it."

	| file bytes |
	file := folder / (aDictionary at: 'binary_filename' ifAbsent: [ aDictionary at: 'filename' ]).
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	file extension = 'wat' ifTrue: [ bytes := WasmModule bytesFromEncodedText: bytes library: self engine library ].
	^ self newModuleFromBytes: bytes
]

{ #category : 'modules' }
WasmScript >> newModuleFromBytes: aByteArray [

	^ WasmModule fromBytes: aByteArray engine: self engine
]

{ #category : 'private' }
WasmScript >> newSpectest [
	"What the documentation of the test suite says about this module. The functions only take their arguments."

	| instance externs |
	instance := (WasmModule
		             fromText: '(module
	(global (export "global_i32") i32 (i32.const 666))
	(global (export "global_i64") i64 (i64.const 666))
	(global (export "global_f32") f32 (f32.const 666.6))
	(global (export "global_f64") f64 (f64.const 666.6))
	(table (export "table") 10 20 funcref)
	(table (export "table64") i64 10 20 funcref)
	(memory (export "memory") 1 2))'
		             engine: self engine) instantiateIn: store.
	externs := Dictionary new.
	instance externsDo: [ :each :extern | externs at: each put: extern ].
	{
		('print' -> #(  )).
		('print_i32' -> #( i32 )).
		('print_i64' -> #( i64 )).
		('print_f32' -> #( f32 )).
		('print_f64' -> #( f64 )).
		('print_i32_f32' -> #( i32 f32 )).
		('print_f64_f64' -> #( f64 f64 )) } do: [ :each |
			externs
				at: each key
				put: (WasmFunction in: store type: (WasmFunctionType from: each value to: #(  )) do: (self blockWith: each value size)) ].
	^ externs
]

{ #category : 'private' }
WasmScript >> newStore [
	"Some scripts make more than a hundred instances, so the store gets higher limits than by default."

	^ (WasmStore on: self engine)
		  instanceCountLimit: 10000;
		  tableCountLimit: 10000;
		  memoryCountLimit: 10000;
		  memoryLimit: 2 ** 40;
		  tableLimit: 2 ** 40;
		  yourself
]

{ #category : 'private' }
WasmScript >> prepareStore [

	store := self newStore.
	converter := nil.
	current := nil.
	spectest := self newSpectest
]

{ #category : 'running' }
WasmScript >> run [
	"Run all commands, also after a failure."

	failures := OrderedCollection new.
	counts := Bag new.
	instances := Dictionary new.
	definitions := Dictionary new.
	self prepareStore.
	[ commands do: [ :each | self runCommand: each ] ] ensure: [ store close ]
]

{ #category : 'running' }
WasmScript >> runCommand: aDictionary [

	| type |
	type := aDictionary at: 'type'.
	counts add: type.
	[ self perform: (self class handlers at: type) with: aDictionary ]
		on: Error
		do: [ :error |
				failures add: ('{1}:{2}: {3}: {4}' format: {
							 name.
							 (aDictionary at: 'line').
							 type.
							 error description }) ]
]

{ #category : 'commands' }
WasmScript >> runDefinition: aDictionary [

	definitions at: (aDictionary at: 'name' ifAbsent: [ '' ]) put: (self newModule: aDictionary)
]

{ #category : 'commands' }
WasmScript >> runInstance: aDictionary [

	self
		keep: (self instantiate: (definitions at: (aDictionary at: 'module' ifAbsent: [ '' ])))
		as: (aDictionary at: 'instance' ifAbsent: [ nil ])
]

{ #category : 'commands' }
WasmScript >> runModule: aDictionary [

	self keep: (self instantiate: (self newModule: aDictionary)) as: (aDictionary at: 'name' ifAbsent: [ nil ])
]

{ #category : 'commands' }
WasmScript >> runRegister: aDictionary [

	instances at: (aDictionary at: 'as') put: (self instanceNamed: (aDictionary at: 'name' ifAbsent: [ nil ]))
]

{ #category : 'private' }
WasmScript >> should: aBlock signal: aClass [

	[
		aBlock value.
		self fail: ('expected {1}, got nothing' format: { aClass name }) ]
		on: aClass
		do: [ :error | error ]
]

{ #category : 'private' }
WasmScript >> shouldTrap: aBlock as: aDictionary [

	| text code |
	text := aDictionary at: 'text'.
	code := [
		        aBlock value.
		        nil ]
		        on: WasmTrap
		        do: [ :trap | trap code ].
	((self class trapCodes at: text) includes: code) ifFalse: [
			self fail: ('expected the trap "{1}", got {2}' format: {
						 text.
						 code }) ]
]

{ #category : 'references' }
WasmScript >> unwrap: aReference [

	^ (self converter at: 'unwrap') value: aReference
]

{ #category : 'references' }
WasmScript >> wrap: anInteger [
	"An object of the host as an anyref."

	^ (self converter at: 'wrap') value: anInteger
]
