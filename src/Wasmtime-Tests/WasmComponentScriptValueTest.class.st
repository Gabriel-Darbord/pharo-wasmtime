"
I test how a value in a script about components becomes an object of Pharo, and how a result is compared with it.

	WasmComponentScriptValueTest suite run
"
Class {
	#name : 'WasmComponentScriptValueTest',
	#superclass : 'TestCase',
	#category : 'Wasmtime-Tests-Development',
	#package : 'Wasmtime-Tests',
	#tag : 'Development'
}

{ #category : 'asserting' }
WasmComponentScriptValueTest >> assert: aText makes: anObject notAny: others [
	"The value in the JSON is this object, and none of the others."

	| value |
	value := WasmComponentScriptValue from: (STONJSON fromString: aText).
	self assert: (value objectIn: nil) equals: anObject.
	self assert: (value matches: anObject in: nil).
	others do: [ :each | self deny: (value matches: each in: nil) ]
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testLists [

	self
		assert: '{"type":"list","value":[{"type":"u8","value":"1"},{"type":"u8","value":"2"}]}'
		makes: #( 1 2 )
		notAny: #( #( 1 ) #( 1 3 ) #( 1 2 3 ) ).
	self assert: ((WasmComponentScriptValue from: (STONJSON fromString: '{"type":"list","value":[{"type":"u8","value":"1"}]}'))
			 matches: #[ 1 ]
			 in: nil).
	self assert: '{"type":"flags","value":["a","b"]}' makes: #( #a #b ) asSet notAny: {
			#( #a ) asSet.
			Set new }
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testNaN [
	"The bits inside do not count."

	| value |
	value := WasmComponentScriptValue type: 'f64' content: '9221120237041090561'.
	self assert: (value matches: Float nan in: nil).
	self deny: (value matches: 1.0 in: nil)
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testNumbers [

	self assert: '{"type":"s8","value":"-128"}' makes: -128 notAny: #( 128 nil ).
	self assert: '{"type":"bool","value":false}' makes: false notAny: #( true nil 0 ).
	self assert: '{"type":"f32","value":"1077936128"}' makes: 3.0 notAny: {
			2.0.
			Float nan }.
	self assert: '{"type":"f64","value":"9223372036854775808"}' makes: -0.0 notAny: #( 0.0 )
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testOption [

	self assert: '{"type":"option","value":null}' makes: nil notAny: #( 1 ).
	self assert: '{"type":"option","value":{"type":"u8","value":"1"}}' makes: 1 notAny: #( nil 2 ).
	self assert: '{"type":"option","value":{"type":"option","value":null}}' makes: (WasmSome of: nil) notAny: {
			nil.
			(WasmSome of: 1) }
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testRecord [
	"The order of the fields counts."

	self
		assert: '{"type":"record","value":[["x",{"type":"u8","value":"1"}],["y",{"type":"u8","value":"2"}]]}'
		makes: {
				(#x -> 1).
				(#y -> 2) } asOrderedDictionary
		notAny: {
				{
					(#y -> 2).
					(#x -> 1) } asOrderedDictionary.
				{
					(#x -> 1).
					(#y -> 3) } asOrderedDictionary }.
	self
		assert: '{"type":"map","value":[[{"type":"u8","value":"1"},{"type":"u8","value":"2"}]]}'
		makes: { (1 -> 2) } asDictionary
		notAny: { { (1 -> 3) } asDictionary }
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testResult [

	self assert: '{"type":"result","value":{"Ok":null}}' makes: WasmResult ok notAny: {
			WasmResult failed.
			(WasmResult ok: 1) }.
	self assert: '{"type":"result","value":{"Err":{"type":"u8","value":"1"}}}' makes: (WasmResult failedWith: 1) notAny: {
			(WasmResult ok: 1).
			(WasmResult failedWith: 2) }
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testTexts [

	self assert: '{"type":"string","value":"ab"}' makes: 'ab' notAny: #( 'a' '' ).
	self assert: '{"type":"char","value":"a"}' makes: $a notAny: #( $b 'a' ).
	self assert: '{"type":"enum","value":"blue"}' makes: #blue notAny: #( #green )
]

{ #category : 'tests' }
WasmComponentScriptValueTest >> testVariant [

	self assert: '{"type":"variant","value":{"case":"a","payload":null}}' makes: #a notAny: #( #b ).
	self assert: '{"type":"variant","value":{"case":"a","payload":{"type":"u8","value":"1"}}}' makes: #a -> 1 notAny: {
			(#b -> 1).
			(#a -> 2) }
]
