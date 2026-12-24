"
I test the modules of others that the package Wasmtime-Examples uses. Without them on the disk I am skipped. The environment variable WASMTIME_DOWNLOAD asks to download them.

#testSameAsCommand gives the same to the module in Pharo and in the command wasmtime, whose path is in the environment variable WASMTIME_COMMAND.

Example:

	WasmPublishedModuleTest run: #testQuickJS
"
Class {
	#name : 'WasmPublishedModuleTest',
	#superclass : 'WasmTestCase',
	#instVars : [
		'folder'
	],
	#category : 'Wasmtime-Tests-Examples',
	#package : 'Wasmtime-Tests',
	#tag : 'Examples'
}

{ #category : 'private' }
WasmPublishedModuleTest >> assertCommand: aCommand givesTheSameFor: aPublishedModule arguments: someArguments [
	"The program sees the folder as '/' in both, and gets the same name."

	| run line |
	run := aPublishedModule module
		       run: (WasmProgram new
				        name: aPublishedModule file basename;
				        arguments: someArguments;
				        readFolder: folder as: '/';
				        yourself)
		       in: aPublishedModule newStore.
	line := String streamContents: [ :stream |
			        stream << aCommand << ' run --dir ''' << folder fullName << '::/'' ''' << aPublishedModule file fullName << ''''.
			        someArguments do: [ :each | stream << ' ''' << each << '''' ].
			        stream << ' > ''' << (folder / 'output') fullName << ''' 2> ''' << (folder / 'errors') fullName << ''' < /dev/null' ].
	self assert: (LibC runCommand: line) isZero equals: run isSuccess.
	self assert: run output equals: (folder / 'output') binaryReadStream upToEnd.
	self assert: run errorOutput equals: (folder / 'errors') binaryReadStream upToEnd.
	^ run
]

{ #category : 'running' }
WasmPublishedModuleTest >> setUp [

	super setUp.
	folder := FileLocator temp asFileReference / ('wasmtime-module-' , UUID new asString36).
	folder ensureCreateDirectory.
	folder / 'main.ts' writeStreamDo: [ :stream |
		stream << 'import { twice } from "./other"; const n: number = 21; console.log(twice(n))' ].
	folder / 'other.js' writeStreamDo: [ :stream | stream << 'export const twice = x => x * 2' ].
	folder / 'primes.js' writeStreamDo: [ :stream |
			stream
			<<
			'let n = 0; for (let i = 2; i < 20000; i++) { let p = true; for (let k = 2; k * k <= i; k++) if (i % k == 0) { p = false; break } if (p) { n++; print(i) } } print(n)' ].
	folder / 'module.wasm' binaryWriteStreamDo: [ :stream |
		stream nextPutAll: #[ 0 97 115 109 1 0 0 0 1 5 1 96 0 1 127 3 2 1 0 7 5 1 1 102 0 0 10 6 1 4 0 65 42 11 ] ]
]

{ #category : 'running' }
WasmPublishedModuleTest >> tearDown [

	folder ifNotNil: [ folder ensureDeleteAll ].
	super tearDown
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testCompiledCodeIsKept [

	| quickJS |
	quickJS := self needModuleOf: WasmQuickJS.
	quickJS module.
	self assert: quickJS compiledFile exists.
	self assert: quickJS readCompiled isNotNil
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testCompiledCodeThatIsNoCode [
	"It is compiled again."

	| quickJS |
	quickJS := self needModuleOf: WasmQuickJS.
	quickJS file copyTo: folder / quickJS file basename.
	quickJS directory: folder.
	quickJS compiledFile writeStreamDo: [ :stream | stream << 'nothing' ].
	self assert: quickJS readCompiled isNil.
	quickJS compile.
	self assert: quickJS readCompiled isNotNil
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testEsbuild [

	| esbuild |
	esbuild := self needModuleOf: WasmEsbuild.
	self assert: (esbuild minify: 'let  answer = 6 * 7 ; alert( answer )') equals: 'let answer=42;alert(answer);' , String lf.
	self assert: (esbuild translate: 'let n: number = 1') equals: 'let n = 1;' , String lf.
	self
		should: [ esbuild minify: 'let let' ]
		raise: WasmError
		whoseDescriptionIncludes: 'ERROR'
		description: 'The error of the program is told.'
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testEsbuildBundle [

	| esbuild text |
	esbuild := self needModuleOf: WasmEsbuild.
	text := esbuild bundle: folder / 'main.ts'.
	self assert: (text includesSubstring: 'x * 2').
	self assert: (text includesSubstring: 'twice(n)')
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testModuleThatIsAbsent [

	self
		should: [
				WasmTools new
					directory: folder;
					compile ]
		raise: WasmError
		whoseDescriptionIncludes: 'WasmTools new download'
		description: 'The message says how to get the module.'
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testQuickJS [

	| javaScript |
	javaScript := self needModuleOf: WasmQuickJS.
	self assert: (javaScript valueOf: '[1, 2, 3].map(x => x * x)') equals: #( 1 4 9 ).
	self assert: (javaScript valueOf: '({ a: null, b: "c" })') equals: {
			('a' -> nil).
			('b' -> 'c') } asDictionary.
	self assert: (javaScript evaluate: 'print("hello")') equals: 'hello' , String lf
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testQuickJSError [

	| javaScript |
	javaScript := self needModuleOf: WasmQuickJS.
	self
		should: [ javaScript evaluate: 'throw new Error("my error")' ]
		raise: WasmError
		whoseDescriptionIncludes: 'my error'
		description: 'The error of the script is told.'
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testQuickJSLimits [

	| javaScript |
	javaScript := self needModuleOf: WasmQuickJS.
	javaScript timeLimit: 200 milliSeconds.
	self should: [ javaScript evaluate: 'while (true) {}' ] raise: WasmTimeLimitError.
	javaScript
		timeLimit: 20 seconds;
		memoryLimit: 20 * 1024 * 1024.
	self
		should: [ javaScript evaluate: 'let a = []; while (true) a.push("x".repeat(100000) + a.length)' ]
		raise: WasmError
		whoseDescriptionIncludes: 'memory'
		description: 'The script is out of memory.'
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testSameAsCommand [

	| command |
	command := self needCommand.
	self timeLimit: 5 minutes.
	{
		(WasmQuickJS -> #( '/primes.js' )).
		(WasmQuickJS -> #( '--eval' 'print(Math.sqrt(2), "a".repeat(3))' )).
		(WasmQuickJS -> #( '--eval' 'throw new Error("wrong")' )).
		(WasmQuickJS -> #( '/none.js' )).
		(WasmEsbuild -> #( '--bundle' '/main.ts' )).
		(WasmEsbuild -> #( '--bundle' '--minify' '--sourcemap=inline' '/main.ts' )).
		(WasmEsbuild -> #( '--bundle' '/none.ts' )).
		(WasmTools -> #( 'print' '/module.wasm' )).
		(WasmTools -> #( 'dump' '/module.wasm' )).
		(WasmTools -> #( 'validate' '/primes.js' )) } do: [ :each |
		self assertCommand: command givesTheSameFor: (self needModuleOf: each key) arguments: each value ]
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testTools [

	| tools |
	tools := self needModuleOf: WasmTools.
	self assert: (tools textOf: #[ 0 97 115 109 1 0 0 0 ]) equals: '(module)' , String lf.
	self should: [ tools textOf: #[ 1 2 3 ] ] raise: WasmError
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testToolsScript [

	| tools script commands |
	tools := self needModuleOf: WasmTools.
	script := folder / 'one.wast'.
	script writeStreamDo: [ :stream |
		stream << '(module (func (export "one") (result i32) i32.const 1)) (assert_return (invoke "one") (i32.const 1))' ].
	commands := (tools scriptFrom: script in: folder) at: 'commands'.
	self assert: (commands collect: [ :each | each at: 'type' ] as: Array) equals: #( 'module' 'assert_return' ).
	self assert: (folder / (commands first at: 'filename')) exists
]

{ #category : 'tests' }
WasmPublishedModuleTest >> testWrongChecksum [

	self
		should: [ WasmQuickJS new install: folder / 'module.wasm' ]
		raise: WasmError
		whoseDescriptionIncludes: 'SHA-256'
		description: 'Another file is refused.'
]
