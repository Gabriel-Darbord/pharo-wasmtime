"
I check what the inspector shows for a module, its memory, its instances, its traps and a program.

	WasmInspectionTest suite run
"
Class {
	#name : 'WasmInspectionTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Running',
	#package : 'Wasmtime-Tests',
	#tag : 'Running'
}

{ #category : 'private' }
WasmInspectionTest >> moduleWithMemory [

	^ WasmModule fromText: '(module (import "a" "f" (func (param i32) (result i32)))
	(memory (export "data") 1)
	(data (i32.const 32) "Hello, Pharo") (data (i32.const 60) "abc") (data (i32.const 65532) "last"))'
]

{ #category : 'private' }
WasmInspectionTest >> panesOf: anObject [
	"The panes that the inspector shows for this object, by title, without those that every object has."

	| contexts |
	contexts := (StInspectionCollector on: anObject) collectInspectionContexts reject: [ :each |
		            Object includesSelector: each methodSelector ].
	^ (contexts collect: [ :each | each title -> (each basicNewInspectionPresenter: (SpPresenterBuilder newApplication: SpApplication new)) ])
		  asDictionary
]

{ #category : 'private' }
WasmInspectionTest >> rowsOf: aTable [
	"The texts of the cells."

	^ aTable items asArray collect: [ :item | aTable columns collect: [ :column | column readObject: item ] as: Array ]
]

{ #category : 'tests' }
WasmInspectionTest >> testComponent [

	| component panes tree |
	component := WasmComponent fromText: '(component
		(import "my:app/log" (instance (export "write" (func (param "text" string)))))
		(import "greet" (func (param "name" string) (result string))))'.
	panes := self panesOf: component.
	self assert: (panes at: 'WIT') text equals: component wit.
	tree := panes at: 'Imports'.
	self
		assert: (tree roots collect: [ :each | tree columns collect: [ :column | column readObject: each ] as: Array ] as: Array)
		equals: #( #( 'my:app/log' 'interface' '1 functions' ) #( 'greet' 'function' 'func(name: string) -> string' ) ).
	self assert: ((tree childrenFor: tree roots first) collect: [ :each | each key ] as: Array) equals: #( 'write' ).
	self deny: ((self panesOf: (WasmComponent fromText: '(component)')) includesKey: 'Imports')
]

{ #category : 'tests' }
WasmInspectionTest >> testInstance [

	| instance rows |
	instance := (WasmModule fromText:
		             '(module (func (export "one") (result i32) i32.const 1) (global (export "two") i32 (i32.const 2)))') instantiate.
	rows := self rowsOf: ((self panesOf: instance) at: 'Exports').
	self assert: (rows collect: [ :row | row first: 2 ]) equals: #( #( 'one' 'function' ) #( 'two' 'global' ) )
]

{ #category : 'tests' }
WasmInspectionTest >> testMemory [

	| instance panes rows |
	instance := self moduleWithMemory instantiateWith: [ :given | given at: 'a' at: 'f' do: [ :number | number ] ].
	panes := self panesOf: (instance at: 'data').
	rows := (panes at: 'Bytes') items.
	self assert: rows size equals: 65536 / 16.
	self
		assert: ((panes at: 'Bytes') columns collect: [ :column | column readObject: rows third ] as: Array)
		equals: #( '00000020' '48 65 6C 6C 6F 2C 20 50 68 61 72 6F 00 00 00 00' 'Hello, Pharo....' ).
	self assert: (self rowsOf: (panes at: 'Texts')) equals: #( #( '00000020' 'Hello, Pharo' ) #( '0000FFFC' 'last' ) )
]

{ #category : 'tests' }
WasmInspectionTest >> testMemoryInUse [
	"A function of Pharo waits, and the inspector looks at the memory at that time. It must not wait as well."

	| instance entered end process seen |
	entered := Semaphore new.
	end := Semaphore new.
	instance := (WasmModule fromText:
		             '(module (import "a" "wait" (func $wait)) (memory (export "data") 1) (func (export "run") call $wait))')
		            instantiateWith: [ :given |
				            given at: 'a' at: 'wait' do: [
						            entered signal.
						            end wait ] ].
	instance at: 'data'.
	process := [ (instance at: 'run') value ] fork.
	entered wait.
	seen := [ (self panesOf: (instance at: 'data' ifAbsent: [ self fail ])) at: 'Bytes' ] ensure: [ end signal ].
	self assertEmpty: seen items.
	[ process isTerminated ] whileFalse: [ Processor yield ].
	self assert: (WasmMemoryView on: (instance at: 'data')) offsets size equals: 4096
]

{ #category : 'tests' }
WasmInspectionTest >> testMemoryOfAClosedStore [

	| memory view |
	memory := (WasmModule fromText: '(module (memory (export "data") 1))') instantiate at: 'data'.
	view := WasmMemoryView on: memory.
	memory store close.
	self assert: (view hexAt: 0) equals: ''.
	self assertEmpty: view offsets.
	self assertEmpty: view texts
]

{ #category : 'tests' }
WasmInspectionTest >> testModule [

	| panes |
	panes := self panesOf: self moduleWithMemory.
	self assert: (self rowsOf: (panes at: 'Imports')) equals: #( #( 'a' 'f' 'function' '(i32) -> (i32)' ) ).
	self assert: (self rowsOf: (panes at: 'Exports')) equals: #( #( 'data' 'memory' '1 or more pages' ) ).
	self deny: ((self panesOf: (WasmModule fromText: '(module)')) includesKey: 'Imports')
]

{ #category : 'tests' }
WasmInspectionTest >> testProgram [

	| program run |
	run := (WasmModule fromText: '(module (memory (export "memory") 1) (func (export "_start")))') run: WasmProgram new.
	self assert: ((self panesOf: run) at: 'Output') text equals: ''.
	self deny: ((self panesOf: run) includesKey: 'Errors').
	program := WasmProgram new
		           output: (WriteStream on: ByteArray new);
		           yourself.
	run := (WasmModule fromText: '(module (memory (export "memory") 1) (func (export "_start")))') run: program.
	self deny: ((self panesOf: run) includesKey: 'Output')
]

{ #category : 'tests' }
WasmInspectionTest >> testTrap [

	| trap |
	[ ((WasmModule fromText: '(module $calculator (func $fail (export "fail") unreachable))') instantiate at: 'fail') value ]
		on: WasmTrap
		do: [ :error | trap := error ].
	self
		assert: ((self rowsOf: ((self panesOf: trap) at: 'Stack of the module')) first first: 3)
		equals: #( 'fail' '0' 'calculator' )
]
