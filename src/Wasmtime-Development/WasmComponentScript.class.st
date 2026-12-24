"
I run one script about components. A script can also have modules, and my superclass runs those.

Example:

	| folder script |
	folder := FileLocator temp / 'wasm-script'.
	(folder ensureCreateDirectory / 'two.wast') writeStreamDo: [ :stream |
		stream << '(component (import ""host-return-two"" (func $f (result u32))) (core func $f (canon lower (func $f))) (core module $m (import """" ""f"" (func $f (result i32))) (func (export ""two"") (result i32) call $f)) (core instance $i (instantiate $m (with """" (instance (export ""f"" (func $f)))))) (func (export ""two"") (result u32) (canon lift (core func $i ""two"")))) (assert_return (invoke ""two"") (u32.const 2))' ].
	script := WasmComponentScript fromFile: folder / 'two.wast' in: folder.
	script run.
	script failures ""an empty collection""

Each instance of a component has a store of its own, as in the command wasmtime, because no component of a store runs after an error in one of them. For a trap I compare the words, which are those of Wasmtime.

The scripts import functions and resources from an interface named host. #giveHostTo: has them, as in crates/wast/src/spectest.rs of Wasmtime. They also import the modules of an earlier component by its name.

Instance variables:
- stores: the WasmStore of each instance of a component
- modules: for each component, the bytes of the modules that it exports, by name
- dropCount: how many objects of resource1 were dropped
- lastDropped: the number of the last one
"
Class {
	#name : 'WasmComponentScript',
	#superclass : 'WasmScript',
	#instVars : [
		'stores',
		'dropCount',
		'lastDropped',
		'modules'
	],
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'accessing' }
WasmComponentScript class >> leftOut [
	"How a command is counted that uses a component that could not be made."

	^ 'left out'
]

{ #category : 'commands' }
WasmComponentScript >> act: aDictionary [
	"Answer an array of the results. When the function has a result of WIT, a script expects it as a value, also when it says what went wrong."

	| action function arguments answer |
	action := aDictionary at: 'action'.
	function := (self instanceNamed: (action at: 'module' ifAbsent: [ nil ])) at: (action at: 'field').
	arguments := (action at: 'args') collect: [ :each | (WasmComponentScriptValue from: each) objectIn: self ] as: Array.
	answer := [ function valueWithArguments: arguments ]
		          on: WasmResultError
		          do: [ :error | WasmResult failedWith: error value ].
	^ function type resultType ifNil: [ #(  ) ] ifNotNil: [ :type | { (type answerFrom: answer) } ]
]

{ #category : 'host' }
WasmComponentScript >> check: anObject is: aNumber [

	anObject = aNumber ifFalse: [
			self fail: ('the resource is {1}, and not {2}' format: {
						 anObject.
						 aNumber }) ]
]

{ #category : 'private' }
WasmComponentScript >> expectedFrom: aDictionary [

	^ WasmComponentScriptValue from: aDictionary
]

{ #category : 'modules' }
WasmComponentScript >> forgetWhatIsMadeBy: aDictionary [

	(aDictionary at: 'type') = 'module_definition' ifTrue: [
		^ definitions removeKey: (aDictionary at: 'name' ifAbsent: [ '' ]) ifAbsent: [ ] ].
	current := nil.
	instances removeKey: (aDictionary at: 'name' ifAbsent: [ aDictionary at: 'instance' ifAbsent: [ nil ] ]) ifAbsent: [ ]
]

{ #category : 'host' }
WasmComponentScript >> giveHostTo: someImports [
	"The interface named wasmtime is in the test program of Wasmtime only. Nothing in C sets the fuel of a host call."

	| host |
	someImports
		at: 'host-echo-u32' do: [ :number | number ];
		at: 'host-return-two' do: [ 2 ];
		at: 'wasmtime' at: 'gc' do: [ someImports store collectGarbage ];
		at: 'wasmtime' at: 'set-hostcall-fuel' do: [ :number |  ].
	host := someImports interfaceAt: 'host'.
	host
		at: 'return-three' do: [ 3 ];
		at: 'nested' at: 'return-four' do: [ 4 ];
		at: 'return-hi' do: [ 'hi' ];
		at: 'simple-module' put: (WasmModule
				 fromText: '(module (global (export "g") i32 (i32.const 100)) (func (export "f") (result i32) (i32.const 101)))'
				 engine: self engine).
	self giveResourcesTo: host
]

{ #category : 'host' }
WasmComponentScript >> giveResourcesTo: aGivenInterface [
	"An object of resource1 is its number."

	aGivenInterface
		at: '[constructor]resource1' do: [ :number | number ];
		at: '[resource-drop]resource1' do: [ :object |
				dropCount := dropCount + 1.
				lastDropped := object ];
		at: '[static]resource1.assert' do: [ :object :number | self check: object is: number ];
		at: '[static]resource1.last-drop' do: [ lastDropped ];
		at: '[static]resource1.drops' do: [ dropCount ];
		at: '[method]resource1.simple' do: [ :object :number | self check: object is: number ];
		at: '[method]resource1.take-borrow' do: [ :object :other |  ];
		at: '[method]resource1.take-own' do: [ :object :other |  ]
]

{ #category : 'initialization' }
WasmComponentScript >> initialize [

	super initialize.
	stores := OrderedCollection new.
	modules := IdentityDictionary new.
	dropCount := 0.
	lastDropped := 0
]

{ #category : 'modules' }
WasmComponentScript >> instantiate: aModule [
	"The component gets the host, and what the earlier ones with a name export: their modules only, because the functions and resources of a component cannot be given to another one."

	| componentStore given |
	aModule class isForComponents ifFalse: [ ^ super instantiate: aModule ].
	componentStore := self newStore.
	stores add: componentStore.
	given := WasmComponentImports in: componentStore.
	self giveHostTo: given.
	instances keysAndValuesDo: [ :instanceName :instance |
			given at: instanceName put: Object new.
			self modulesOf: instance do: [ :moduleName :module | given at: instanceName at: moduleName put: module ] ].
	^ given instantiate: aModule
]

{ #category : 'testing' }
WasmComponentScript >> isPossible: aDictionary [
	"Whether what the command uses was made."

	(aDictionary at: 'type') = 'module_instance' ifTrue: [ ^ definitions includesKey: (aDictionary at: 'module' ifAbsent: [ '' ]) ].
	aDictionary at: 'action' ifPresent: [ :action |
		^ (action at: 'module' ifAbsent: [ nil ]) ifNil: [ current isNotNil ] ifNotNil: [ :module | instances includesKey: module ] ].
	^ true
]

{ #category : 'modules' }
WasmComponentScript >> modulesOf: anInstance do: aBlock [
	"An instance of a module has none."

	(anInstance isKindOf: WasmComponentInstance) ifFalse: [ ^ self ].
	(modules at: anInstance component) keysAndValuesDo: [ :moduleName :bytes |
		aBlock value: moduleName value: (WasmModule fromBytes: bytes engine: self engine) ]
]

{ #category : 'modules' }
WasmComponentScript >> newModuleFromBytes: aByteArray [

	| component |
	(WasmComponent isComponent: aByteArray) ifFalse: [ ^ super newModuleFromBytes: aByteArray ].
	component := WasmComponent fromBytes: aByteArray engine: self engine.
	modules at: component put: (WasmScriptModules in: aByteArray).
	^ component
]

{ #category : 'running' }
WasmComponentScript >> run [

	[ super run ] ensure: [ stores do: [ :each | each close ] ]
]

{ #category : 'running' }
WasmComponentScript >> runCommand: aDictionary [
	"When a component cannot be made, nothing can be said about what follows for it. Only the first failure counts."

	(#( 'module' 'module_definition' 'module_instance' ) includes: (aDictionary at: 'type')) ifTrue: [
		self forgetWhatIsMadeBy: aDictionary ].
	(self isPossible: aDictionary) ifFalse: [ ^ counts add: self class leftOut ].
	super runCommand: aDictionary
]

{ #category : 'private' }
WasmComponentScript >> shouldTrap: aBlock as: aDictionary [
	"The words of Wasmtime must have those of the script in them. For most traps this library has its own words, and a code that says which words of Wasmtime they stand for."

	| text words |
	text := aDictionary at: 'text'.
	words := [
		         aBlock value.
		         'nothing' ]
		         on: WasmError
		         do: [ :error | self wordsOf: error ].
	(words includesSubstring: text) ifFalse: [
			self fail: ('expected the trap "{1}", got {2}' format: {
						 text.
						 words }) ]
]

{ #category : 'private' }
WasmComponentScript >> wordsOf: anError [
	"What Wasmtime said, or would say: this library does not call a component that cannot run any more."

	(anError isKindOf: WasmClosedError) ifTrue: [ ^ 'wasm trap: cannot enter component instance' ].
	(anError isKindOf: WasmTrap) ifFalse: [ ^ anError description ].
	^ WasmTrap nativeTexts keys
		  detect: [ :each | (WasmTrap forNativeText: each frames: #(  )) code = anError code ]
		  ifFound: [ :text | 'wasm trap: ' , text ]
		  ifNone: [ anError messageText ]
]
