"
I test what runs the WebAssembly test suite: a script that is right must pass, and one that is wrong must not. The suite itself is run by scripts/run_suite.sh.

	WasmSuiteTest suite run

Instance variables:
- folder: where the scripts of a test are
- suite: the WasmSuite that ran them
"
Class {
	#name : 'WasmSuiteTest',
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
WasmSuiteTest >> moduleText [

	^ '(module (func $f) (global (export "g") f32 (f32.const nan:0x200001)) (func (export "i64") (param i64) (result i64) local.get 0) (func (export "f32") (param f32) (result f32) local.get 0) (func (export "v128") (param v128) (result v128) local.get 0) (func (export "extern") (param externref) (result externref) local.get 0) (func (export "func") (result funcref) ref.func $f) (func (export "div") (param i32) (result i32) (i32.div_s (i32.const 1) (local.get 0))) (func (export "two") (result i32 f64) i32.const 1 f64.const -0) (elem declare func $f))'
]

{ #category : 'running' }
WasmSuiteTest >> runLines: someLines [
	"Run a script that has the module in line 1 and an assertion in each other line."

	| file |
	file := folder / 'script.wast'.
	file writeStreamDo: [ :stream |
			stream
				<< self moduleText;
				lf.
			someLines do: [ :each |
					stream
						<< each;
						lf ] ].
	^ suite runFile: file
]

{ #category : 'running' }
WasmSuiteTest >> setUp [

	super setUp.
	self needModuleOf: WasmTools.
	folder := (FileLocator temp / ('wasm-suite-test-' , UUID new asString)) asFileReference ensureCreateDirectory.
	suite := WasmSuite new
]

{ #category : 'running' }
WasmSuiteTest >> tearDown [

	folder ifNotNil: [ folder ensureDeleteAll ].
	super tearDown
]

{ #category : 'tests' }
WasmSuiteTest >> testAssertionsThatDoNotHold [
	"Each one is wrong in one thing only, and each one is found."

	| lines script |
	lines := #( '(assert_return (invoke "i64" (i64.const 1)) (i64.const 2))'
	            '(assert_return (get "g") (f32.const nan:0x600001))' '(assert_return (invoke "f32" (f32.const nan:0x600000)) (f32.const nan:canonical))'
	            '(assert_return (invoke "f32" (f32.const 0)) (f32.const -0))'
	            '(assert_return (invoke "v128" (v128.const i32x4 1 2 3 4)) (v128.const i32x4 1 2 3 5))'
	            '(assert_return (invoke "extern" (ref.extern 7)) (ref.extern 8))'
	            '(assert_return (invoke "extern" (ref.extern 7)) (ref.null extern))'
	            '(assert_return (invoke "func") (ref.null func))' '(assert_return (invoke "two") (i32.const 1))'
	            '(assert_trap (invoke "div" (i32.const 0)) "integer overflow")'
	            '(assert_trap (invoke "div" (i32.const 1)) "integer divide by zero")'
	            '(assert_invalid (module (func)) "type mismatch")' '(assert_malformed (module quote "(func)") "unexpected end")'
	            '(assert_unlinkable (module (import "spectest" "print" (func))) "unknown import")' ).
	script := self runLines: lines.
	self assert: script failedLines equals: ((2 to: lines size + 1) collect: [ :line | 'script.wast:' , line asString ] as: Array).
	self deny: suite isPassed.
	self assert: (suite report includesSubstring: '14 failures in 1 files')
]

{ #category : 'tests' }
WasmSuiteTest >> testAssertionsThatHold [

	| lines script |
	lines := #( '(assert_return (invoke "i64" (i64.const -1152921504606846977)) (i64.const -1152921504606846977))'
	            '(assert_return (get "g") (f32.const nan:0x200001))' '(assert_return (invoke "f32" (f32.const nan)) (f32.const nan:canonical))'
	            '(assert_return (invoke "f32" (f32.const nan:0x600000)) (f32.const nan:arithmetic))'
	            '(assert_return (invoke "v128" (v128.const f32x4 1 nan -0 inf)) (v128.const f32x4 1 nan:canonical -0 inf))'
	            '(assert_return (invoke "extern" (ref.extern 7)) (ref.extern 7))'
	            '(assert_return (invoke "extern" (ref.null extern)) (ref.null extern))'
	            '(assert_return (invoke "func") (ref.func))' '(assert_return (invoke "two") (i32.const 1) (f64.const -0))'
	            '(assert_trap (invoke "div" (i32.const 0)) "integer divide by zero")'
	            '(assert_invalid (module (func (result i32))) "type mismatch")'
	            '(assert_malformed (module quote "(func") "unexpected end")'
	            '(assert_unlinkable (module (import "spectest" "none" (func))) "unknown import")' ).
	script := self runLines: lines.
	self assertEmpty: script failures.
	self assert: script assertionCount equals: lines size.
	self assert: suite isPassed
]

{ #category : 'tests' }
WasmSuiteTest >> testDisabledFeature [
	"The scripts of the suite that need a feature can be found."

	| lines |
	lines := #( '(module (func $f return_call $f))' ).
	self assertEmpty: (self runLines: lines) failures.
	suite := WasmSuite new.
	suite disable: #tailCalls.
	self assert: (self runLines: lines) failedLines equals: #( 'script.wast:2' ).
	self assert: (suite commandOptions endsWith: ' -W tail-call=n')
]

{ #category : 'tests' }
WasmSuiteTest >> testKnownFailure [
	"It must be there: the list is wrong when it holds."

	| file |
	file := folder / 'utf8-invalid-encoding.wast'.
	file writeStreamDo: [ :stream |
			210 timesRepeat: [ stream lf ].
			stream << '(assert_malformed (module quote "(func (export \"\\u{1__F600}\"))") "illegal escape")' ].
	suite runFile: file.
	self assert: suite knownFailures equals: #( 'utf8-invalid-encoding.wast:211' ).
	self assert: suite isPassed.
	file delete.
	file writeStreamDo: [ :stream | stream << '(module)' ].
	suite := WasmSuite new.
	suite runFile: file.
	self deny: suite isPassed
]

{ #category : 'tests' }
WasmSuiteTest >> testSameAsCommand [

	| command |
	command := self needCommand.
	self runLines: #( '(assert_return (invoke "i64" (i64.const 1)) (i64.const 1))' ).
	self assert: (suite isSameAs: command in: folder).
	self runLines: #( '(assert_return (invoke "i64" (i64.const 1)) (i64.const 2))' ).
	self assertCollection: (suite compareWith: command in: folder) hasSameElements: #( 'script.wast' )
]
