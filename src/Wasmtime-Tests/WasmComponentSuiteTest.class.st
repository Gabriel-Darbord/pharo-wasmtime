"
I test what runs the test suites for components: a script that is right must pass, and one that is wrong must not. The suites themselves are run by scripts/run_suite.sh.

	WasmComponentSuiteTest suite run

Instance variables:
- folder: where the scripts of a test are
- suite: the WasmComponentRegressionSuite that ran them
"
Class {
	#name : 'WasmComponentSuiteTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'folder',
		'suite'
	],
	#category : 'Wasmtime-Tests-Development',
	#package : 'Wasmtime-Tests',
	#tag : 'Development'
}

{ #category : 'accessing' }
WasmComponentSuiteTest >> componentText [
	"In one line. The function trap has the one instruction that says so."

	^ '(component definition $c (core module $m (func (export "next") (param i32) (result i32) (i32.add (local.get 0) (i32.const 1))) (func (export "trap") unreachable)) (core instance $i (instantiate $m)) (func (export "next") (param "n" u8) (result u32) (canon lift (core func $i "next"))) (func (export "trap") (canon lift (core func $i "trap"))))'
]

{ #category : 'running' }
WasmComponentSuiteTest >> runLines: someLines named: aName [
	"Run a script that has the component in line 1, an instance of it in line 2, and the others after these."

	| file |
	file := folder / aName.
	file
		ensureDelete;
		writeStreamDo: [ :stream |
				stream
					<< self componentText;
					lf;
					<< '(component instance $i $c)';
					lf.
				someLines do: [ :each |
						stream
							<< each;
							lf ] ].
	^ suite runFile: file
]

{ #category : 'running' }
WasmComponentSuiteTest >> setUp [

	super setUp.
	self needModuleOf: WasmTools.
	folder := (FileLocator temp / ('wasm-suite-test-' , UUID new asString)) asFileReference ensureCreateDirectory.
	suite := WasmComponentRegressionSuite new
]

{ #category : 'running' }
WasmComponentSuiteTest >> tearDown [

	folder ifNotNil: [ folder ensureDeleteAll ].
	super tearDown
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testAcceptedFailures [
	"They must happen, and as often as the list says."

	| line |
	line := '(assert_unlinkable (component (import "host-return-two" (instance))) "expected instance found func")'.
	self runLines: { line } named: 'import.wast'.
	self assert: suite knownFailures size equals: 1.
	self assert: suite isPassed.
	self assert: (suite report includesSubstring: '1 failures in 1 files, 1 of them known').
	{
		#(  ).
		{
			line.
			line }.
		#( '(assert_return (invoke "trap"))' ) } do: [ :lines |
			suite := WasmComponentRegressionSuite new.
			self runLines: lines named: 'import.wast'.
			self deny: suite isPassed ]
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testAssertionsThatDoNotHold [
	"Each one is wrong in one thing only, and each one is found."

	| lines script |
	lines := #( '(assert_return (invoke "next" (u8.const 41)) (u32.const 41))'
	            '(assert_return (invoke "next" (u8.const 41)))' '(assert_return (invoke "trap"))' '(component instance $i $c)'
	            '(assert_trap (invoke "trap") "list content out-of-bounds")'
	            '(component instance $i $c)' '(assert_trap (invoke "next" (u8.const 1)) "unreachable")'
	            '(assert_invalid (component) "unknown function")' '(assert_unlinkable (component (import "host-return-two" (func (result u32)))) "was not found")' ).
	script := self runLines: lines named: 'script.wast'.
	self assert: script failedLines equals: (#( 3 4 5 7 9 10 11 ) collect: [ :line | 'script.wast:' , line asString ] as: Array).
	self deny: suite isPassed
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testAssertionsThatHold [

	| script |
	script := self
		          runLines:
			          #( '(assert_return (invoke "next" (u8.const 41)) (u32.const 42))'
			             '(assert_return (invoke $i "next" (u8.const 255)) (u32.const 256))'
			             '(assert_trap (invoke "trap") "unreachable")' '(assert_trap (invoke "next" (u8.const 1)) "wasm trap: cannot enter component instance")'
			             '(assert_invalid (component (export "a" (func 0))) "unknown function")'
			             '(assert_malformed (component quote "(component") "expected")'
			             '(assert_unlinkable (component (import "nobody" (func))) "was not found")' )
		          named: 'script.wast'.
	self assertEmpty: script failures.
	self assert: script assertionCount equals: 7.
	self assert: suite isPassed
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testComponentThatCannotBeMade [
	"It is one failure. What follows is left out, until there is another component."

	| script |
	script := self
		          runLines: #( '(component (import "nobody" (func)))' '(assert_return (invoke "next" (u8.const 1)) (u32.const 2))'
			             '(assert_return (invoke $i "next" (u8.const 1)) (u32.const 3))'
			             '(component instance $j $none)' '(assert_return (invoke "next" (u8.const 1)) (u32.const 3))' )
		          named: 'script.wast'.
	self assert: script failedLines equals: #( 'script.wast:3' 'script.wast:5' ).
	self assert: (script counts occurrencesOf: WasmComponentScript leftOut) equals: 3
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testFeaturesOfAFile [
	"The scripts of Wasmtime say what they need in lines that begin with a sign."

	| map file |
	map := '(component (type (map u32 string)))'.
	self assertEmpty: (self runLines: { map } named: 'map.wast') failures.
	self
		assert: (self
				 runLines: {
						 ';;! component_model_map = false'.
						 ';;! component_model_gc = true'.
						 map }
				 named: 'no-map.wast') failedLines
		equals: #( 'no-map.wast:5' ).
	file := folder / 'no-map.wast'.
	self assert: (suite featuresFor: file) equals: { (#componentMaps -> false) }.
	self assert: ((suite commandOptionsFor: file) includesSubstring: ' -W component-model-map=n ')
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testFiles [
	"With their folders, and without those of the asynchronous part."

	#( 'b.wast' 'values/a.wast' 'values/readme.md' 'async/c.wast' ) do: [ :each |
			| file |
			file := folder resolve: each.
			file parent ensureCreateDirectory.
			file writeStreamDo: [ :stream | stream << '(component)' ] ].
	suite runFilesIn: folder.
	self assert: (suite scripts collect: [ :each | each name ] as: Array) equals: #( 'b.wast' 'values/a.wast' )
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testHost [
	"What the scripts import from the interface named host."

	self assertEmpty: (self
			 runLines:
				 #( '(component (import "host" (instance $host (export "return-three" (func (result u32))) (export "simple-module" (core module (export "f" (func (result i32))))))))'
				    '(component (import "host-return-two" (func $two (result u32))) (core func $two (canon lower (func $two))) (core module $m (import "" "two" (func $two (result i32))) (func (export "two") (result i32) call $two)) (core instance $i (instantiate $m (with "" (instance (export "two" (func $two)))))) (func (export "two") (result u32) (canon lift (core func $i "two"))))'
				    '(assert_return (invoke "two") (u32.const 2))' )
			 named: 'script.wast') failures
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testModuleOfAnEarlierComponent [

	| script |
	script := self
		          runLines: #( '(component $given (core module $m (func (export "f"))) (export "m" (core module $m)))'
			             '(component (import "given" (instance (export "m" (core module (export "f" (func)))))))'
			             '(assert_unlinkable (component (import "given" (instance (export "m" (core module (export "g" (func))))))) "module export `g` not defined")'
			             '(component (import "given" (instance (export "n" (core module)))))' )
		          named: 'script.wast'.
	self assert: script failedLines equals: #( 'script.wast:6' )
]

{ #category : 'tests' }
WasmComponentSuiteTest >> testSameAsCommand [

	| command |
	command := self needCommand.
	self runLines: #( '(assert_return (invoke "next" (u8.const 1)) (u32.const 2))' ) named: 'script.wast'.
	self assert: (suite isSameAs: command in: folder).
	self runLines: #( '(assert_return (invoke "next" (u8.const 1)) (u32.const 3))' ) named: 'script.wast'.
	self assertCollection: (suite compareWith: command in: folder) hasSameElements: #( 'script.wast' )
]
