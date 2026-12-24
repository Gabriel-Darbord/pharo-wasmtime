"
I collect what a component gets from Pharo. It gets nothing else, and says so with a WasmLinkError when something is missing.

Example:

	| messages instance |
	messages := OrderedCollection new.
	instance := (WasmComponent fromText: '(component
		(import ""count"" (func $count (param ""number"" u32) (result u32)))
		(core func $count (canon lower (func $count)))
		(core module $code
			(import """" ""count"" (func $count (param i32) (result i32)))
			(func (export ""run"") (result i32) (call $count (i32.const 3))))
		(core instance $code (instantiate $code (with """" (instance (export ""count"" (func $count))))))
		(func (export ""run"") (result u32) (canon lift (core func $code ""run""))))') instantiateWith: [ :given |
			given at: 'count' do: [ :number |
				messages add: number.
				number * 2 ] ].
	(instance at: 'run') value ""6""

An object can answer for a whole interface, with #at:put:, see WasmInterfaceMessage.

Instance variables:
- store: the WasmStore where the instance will live
- usesSystem: whether the component gets the interfaces of WASI from Wasmtime
"
Class {
	#name : 'WasmComponentImports',
	#superclass : 'WasmGivenInterface',
	#instVars : [
		'store',
		'usesSystem'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentImports class >> in: aStore [

	^ self new
		  store: aStore;
		  yourself
]

{ #category : 'programs' }
WasmComponentImports >> addProgram: aProgram [
	"Give the component WASI 0.2, with what the program says. Also a component that is no program can need it. Answer the WasmComponentRun, which collects what the component prints."

	| run |
	run := WasmComponentRun of: aProgram in: store.
	usesSystem := true.
	^ run
]

{ #category : 'initialization' }
WasmComponentImports >> initialize [

	super initialize.
	usesSystem := false
]

{ #category : 'instantiating' }
WasmComponentImports >> instantiate: aComponent [

	aComponent engine == store engine ifFalse: [
		WasmWrongStoreError signal: 'The component was compiled by another engine than the one of this store.' ].
	^ (WasmComponentLinker for: aComponent with: self) instantiate
]

{ #category : 'accessing' }
WasmComponentImports >> store [
	"Where the instance will live."

	^ store
]

{ #category : 'initialization' }
WasmComponentImports >> store: aStore [

	store := aStore
]

{ #category : 'testing' }
WasmComponentImports >> usesSystem [
	"Whether the component gets the interfaces of WASI as well."

	^ usesSystem
]
