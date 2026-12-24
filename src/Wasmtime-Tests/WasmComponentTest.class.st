"
I test what is known of a component before it runs, and how a component and a module are told apart. Example:

	WasmComponentTest run: #testWit
"
Class {
	#name : 'WasmComponentTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'support' }
WasmComponentTest >> componentWithInterface [

	^ WasmComponent fromText: '(component
		(import "my:app/files" (instance
			(type $l (enum "low" "high"))
			(export "level" (type $level (eq $l)))
			(type $p (record (field "x" u32) (field "names" (list string))))
			(export "place" (type $place (eq $p)))
			(type $v (variant (case "circle" f32) (case "nothing")))
			(export "shape" (type $shape (eq $v)))
			(type $f (flags "read" "write"))
			(export "rights" (type (eq $f)))
			(type $u u32)
			(export "id" (type (eq $u)))
			(export "file" (type $file (sub resource)))
			(export "empty" (type (sub resource)))
			(export "part" (component))
			(export "[constructor]file" (func (param "init" (list u8)) (result (own $file))))
			(export "[method]file.write" (func (param "self" (borrow $file)) (param "at" $place) (result (result (option u64) (error $level)))))
			(export "[static]file.merge" (func (param "a" (own $file)) (param "b" (own $file)) (result (own $file))))
			(export "log" (func (param "level" $level) (param "words" (map string bool)) (param "what" (tuple char f64 $shape))))))
		(import "greet" (func (param "name" string) (result string)))
		(import "check" (func (result (result))))
		(import "try" (func (result (result (error string)))))
		(import "code" (core module)))'
]

{ #category : 'running' }
WasmComponentTest >> setUp [

	super setUp.
	self needLibrary
]

{ #category : 'tests' }
WasmComponentTest >> testAsynchronousPartIsRefused [

	#( '(component (import "a" (func async)))' '(component (import "a" (func (result (future u8)))))'
	   '(component (import "a" (func (param "b" (stream u8)))))' '(component (import "a" (func (param "b" error-context))))' ) do: [
		:each | self should: [ WasmComponent fromText: each ] raise: WasmModuleError ]
]

{ #category : 'tests' }
WasmComponentTest >> testClose [

	| component |
	component := WasmComponent fromText: '(component)'.
	self assert: component isOpen.
	component close.
	self deny: component isOpen.
	self should: [ component compiledBytes ] raise: WasmClosedError
]

{ #category : 'tests' }
WasmComponentTest >> testComponentIsNoModule [

	| bytes |
	bytes := WasmComponent bytesFromText: '(component)'.
	{
		[ WasmModule fromBytes: bytes ].
		[ WasmModule validate: bytes ].
		[ WasmModule fromText: '(component)' ].
		[ WasmModule fromCompiledBytes: (WasmComponent fromBytes: bytes) compiledBytes engine: WasmEngine default ] } do: [ :each |
			self
				should: each
				raise: WasmModuleError
				whoseDescriptionIncludes: 'Read it with WasmComponent'
				description: 'It says what the bytes are' ]
]

{ #category : 'tests' }
WasmComponentTest >> testFiles [

	| file |
	file := FileReference newTempFilePrefix: 'component' suffix: '.wat'.
	[
		file writeStreamDo: [ :stream | stream << '(component (import "go" (func)))' ].
		self assert: (WasmComponent fromFile: file) imports keys asArray equals: #( 'go' ).
		(WasmComponent fromFile: file) saveCompiledTo: file.
		self assert: (WasmComponent fromCompiledFile: file) imports keys asArray equals: #( 'go' ) ] ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
WasmComponentTest >> testImports [

	| component interface function |
	component := self componentWithInterface.
	self assert: component imports keys asArray equals: #( 'my:app/files' 'greet' 'check' 'try' 'code' ).
	self
		assert: (component imports values collect: [ :each | each kindName ] as: Array)
		equals: #( 'interface' 'function' 'function' 'function' 'module' ).
	interface := component imports at: 'my:app/files'.
	self assert: (interface resources collect: [ :each | each name ] as: Array) equals: #( 'file' 'empty' ).
	function := interface items at: '[method]file.write'.
	self assert: function isMethod.
	self assert: function resourceName equals: 'file'.
	self assert: function shortName equals: 'write'.
	self assert: function parameterNames equals: #( 'self' 'at' ).
	self assert: function parameterTypes first resource identicalTo: (interface items at: 'file').
	self assert: function parameterTypes last identicalTo: (interface items at: 'place').
	self assert: function printString equals: 'func(self: borrow<file>, at: place) -> result<option<u64>, level>'
]

{ #category : 'tests' }
WasmComponentTest >> testInvalidComponent [

	self should: [ WasmComponent fromText: '(component (import' ] raise: WasmModuleError.
	self should: [ WasmComponent fromBytes: #[ 1 2 3 4 5 6 7 8 9 ] ] raise: WasmModuleError.
	self should: [ WasmComponent fromBytes: #[  ] ] raise: WasmModuleError.
	self
		should: [ WasmComponent fromCompiledBytes: (WasmComponent bytesFromText: '(component)') engine: WasmEngine default ]
		raise: WasmModuleError
]

{ #category : 'tests' }
WasmComponentTest >> testModuleIsNoComponent [

	| bytes |
	bytes := WasmModule bytesFromText: '(module)'.
	self
		should: [ WasmComponent fromBytes: bytes ]
		raise: WasmModuleError
		whoseDescriptionIncludes: 'Read it with WasmModule'
		description: 'It says what the bytes are'.
	self
		should: [ WasmComponent fromCompiledBytes: (WasmModule fromBytes: bytes) compiledBytes engine: WasmEngine default ]
		raise: WasmModuleError
		whoseDescriptionIncludes: 'Read it with WasmModule'
		description: 'It says what the bytes are'
]

{ #category : 'tests' }
WasmComponentTest >> testResourceOfATypeOnly [
	"A component can export the type of an instance, and no instance. Its resources do not exist."

	| component |
	component := WasmComponent fromText:
		             '(component (type $r (resource (rep i32))) (export "real" (type $r)) (type (export "x") (instance (type $t (instance (export "r" (type (sub resource))))) (export "t" (instance (type $t))))))'.
	self assert: component exports keys asArray equals: #( 'real' 'x' ).
	self assert: component instantiate names asArray equals: #( 'real' 'x' )
]

{ #category : 'tests' }
WasmComponentTest >> testResourceOfAnotherInterface [
	"A resource has one identity in the whole component."

	| component |
	component := WasmComponent fromText: '(component
		(import "my:app/types" (instance $types (export "file" (type (sub resource)))))
		(alias export $types "file" (type $file))
		(import "my:app/disk" (instance
			(alias outer 1 $file (type $f))
			(export "document" (type $document (eq $f)))
			(export "file" (type $other (sub resource)))
			(export "open" (func (result (own $document))))
			(export "close" (func (param "it" (own $other)))))))'.
	self
		assert: ((component imports at: 'my:app/disk') items at: 'open') resultType resource
		identicalTo: ((component imports at: 'my:app/types') items at: 'file').
	self
		deny: ((component imports at: 'my:app/disk') items at: 'close') parameterTypes first resource
		identicalTo: ((component imports at: 'my:app/types') items at: 'file')
]

{ #category : 'tests' }
WasmComponentTest >> testWit [

	self assert: (self componentWithInterface wit withLineEndings: String lf) equals: ('world component {
	import my:app/files: interface {
		enum level { low, high }
		record place { x: u32, names: list<string> }
		variant shape { circle(f32), nothing }
		flags rights { read, write }
		type id = u32;
		resource file {
			constructor(init: list<u8>);
			write: func(at: place) -> result<option<u64>, level>;
			merge: static func(a: own<file>, b: own<file>) -> own<file>;
		}
		resource empty;
		part: component;
		log: func(level: level, words: map<string, bool>, what: tuple<char, f64, shape>);
	};
	import greet: func(name: string) -> string;
	import check: func() -> result;
	import try: func() -> result<_, string>;
	import code: core module;
}' withLineEndings: String lf)
]
