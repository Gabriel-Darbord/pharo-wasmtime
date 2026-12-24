"
I test the values of WIT on their way to a component and back, one type after the other, and the errors for wrong ones. Example:

	WasmComponentValueTest run: #testOption
"
Class {
	#name : 'WasmComponentValueTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Components',
	#package : 'Wasmtime-Tests',
	#tag : 'Components'
}

{ #category : 'support' }
WasmComponentValueTest >> assert: anEcho keeps: someObjects [

	someObjects do: [ :each | self assert: (anEcho value: each) equals: each ]
]

{ #category : 'support' }
WasmComponentValueTest >> assert: anEcho refuses: anObject saying: aString [

	self
		should: [ anEcho value: anObject ]
		raise: WasmValueError
		whoseDescriptionIncludes: aString
		description: 'It names the place and the type'
]

{ #category : 'support' }
WasmComponentValueTest >> echoOf: aType [

	^ WasmEchoComponent of: aType
]

{ #category : 'support' }
WasmComponentValueTest >> echoOfDefined: aType named: aName [
	"A type that needs a name."

	^ WasmEchoComponent of: '$t' with: ('(type $local {1}) (export $t "{2}" (type $local))' format: {
				   aType.
				   aName })
]

{ #category : 'support' }
WasmComponentValueTest >> matrixFrom: aNumber [

	^ {
		  (#'cell-count' -> aNumber).
		  (#label -> 'a') } asOrderedDictionary
]

{ #category : 'running' }
WasmComponentValueTest >> setUp [

	super setUp.
	self needLibrary
]

{ #category : 'tests' }
WasmComponentValueTest >> testBoolean [

	| echo |
	echo := self echoOf: 'bool'.
	self assert: echo keeps: #( true false ).
	self assert: echo refuses: 1 saying: '1 is not a value of type bool'
]

{ #category : 'tests' }
WasmComponentValueTest >> testCharacter [

	| echo |
	echo := self echoOf: 'char'.
	self assert: echo keeps: {
			$a.
			(Character value: 0).
			(Character value: 16rD7FF).
			(Character value: 16rE000).
			(Character value: 16r10FFFF) }.
	{
		(Character value: 16rD800).
		(Character value: 16rDFFF).
		'a'.
		97 } do: [ :each | self assert: echo refuses: each saying: 'is not a value of type char' ]
]

{ #category : 'tests' }
WasmComponentValueTest >> testEnum [

	| echo |
	echo := self echoOfDefined: '(enum "low" "very-high")' named: 'level'.
	self assert: echo keeps: #( low #'very-high' ).
	self assert: (echo value: 'low') identicalTo: #low.
	self assert: echo refuses: #middle saying: '#middle is no case of level. There are: low, very-high.'
]

{ #category : 'tests' }
WasmComponentValueTest >> testFlags [

	| echo many |
	echo := self echoOfDefined: '(flags "read" "write")' named: 'rights'.
	self assert: echo keeps: {
			Set new.
			(Set with: #write).
			#( read write ) asSet }.
	self assert: (echo value: #( write read write )) equals: #( read write ) asSet.
	self assert: echo refuses: #( read run ) saying: '#run is no flag of rights'.
	self assert: echo refuses: #read saying: 'is not a value of type rights'.
	many := (1 to: 32) collect: [ :each | ('f' , each asString) asSymbol ].
	echo := self echoOfDefined: '(flags ' , (' ' join: (many collect: [ :each | '"' , each , '"' ])) , ')' named: 'many'.
	self assert: echo keeps: {
			many asSet.
			(Set with: many last) }
]

{ #category : 'tests' }
WasmComponentValueTest >> testFloats [

	| echo |
	echo := self echoOf: 'f64'.
	self assert: echo keeps: {
			0.1.
			1.0e300.
			Float infinity.
			Float infinity negated.
			Float fminDenormalized }.
	self assert: (echo value: Float nan) isNaN.
	self assert: (echo value: -0.0) asIEEE64BitWord equals: -0.0 asIEEE64BitWord.
	self assert: (echo value: 1 / 4) equals: 0.25.
	self assert: echo refuses: '1' saying: 'is not a value of type f64'.
	echo := self echoOf: 'f32'.
	self assert: echo keeps: {
			0.25.
			Float infinity }.
	self assert: (echo value: 0.1) closeTo: 0.1.
	self assert: (echo value: 1.0e300) equals: Float infinity
]

{ #category : 'tests' }
WasmComponentValueTest >> testIntegers [
	"The smallest and the largest value of each type go through, and the next one does not."

	#( 8 16 32 64 ) do: [ :bits |
			{
				('u' -> 0).
				('s' -> (2 ** (bits - 1)) negated) } do: [ :each |
					| echo type maximum |
					type := each key , bits asString.
					echo := self echoOf: type.
					maximum := each value + (2 ** bits) - 1.
					self assert: echo keeps: {
							each value.
							1.
							maximum }.
					{
						(each value - 1).
						(maximum + 1).
						1.0 } do: [ :wrong | self assert: echo refuses: wrong saying: 'is not a value of type ' , type ] ] ]
]

{ #category : 'tests' }
WasmComponentValueTest >> testLimitOfAnAnswer [
	"Wasmtime counts 48 bytes for each value in a list, and stops at 128 MiB. Pharo can give more than a component can."

	| component most |
	component := WasmComponent fromText: '(component
	(core module $code
		(memory (export "memory") 100)
		(func (export "make") (param i32) (result i32) (i32.store (i32.const 4) (local.get 0)) (i32.const 0)))
	(core instance $code (instantiate $code))
	(func (export "make") (param "size" u32) (result (list u8))
		(canon lift (core func $code "make") (memory (core memory $code "memory")))))'.
	most := 128 * 1024 * 1024 // 48.
	self assert: ((component instantiate at: 'make') value: most) size equals: most.
	self
		should: [ (component instantiate at: 'make') value: most + 1 ]
		raise: WasmTrap
		withExceptionDo: [ :error | self assert: error code equals: #hostcallFuelExhausted ]
]

{ #category : 'tests' }
WasmComponentValueTest >> testList [

	| echo |
	echo := self echoOf: '(list string)'.
	self assert: echo keeps: #( #(  ) #( 'a' '' ) ).
	self assert: (echo value: (OrderedCollection with: 'a')) equals: #( 'a' ).
	self assert: echo refuses: #( 'a' 5 ) saying: 'element 2: 5 is not a value of type string'.
	self assert: echo refuses: (Set with: 'a') saying: 'is not a value of type list<string>'
]

{ #category : 'tests' }
WasmComponentValueTest >> testListOfBytes [
	"It is a ByteArray, because it holds data most of the time."

	| echo |
	echo := self echoOf: '(list u8)'.
	self assert: echo keeps: {
			#[  ].
			#[ 0 255 ].
			(ByteArray new: 100000 withAll: 7) }.
	self assert: (echo value: #( 1 2 )) equals: #[ 1 2 ].
	self assert: echo refuses: #( 1 256 ) saying: 'element 2: 256 is not a value of type u8'
]

{ #category : 'tests' }
WasmComponentValueTest >> testListThatGrows [
	"The component gets what is there when the list is copied, and nothing is written after the end of the memory in C."

	| list back |
	list := WasmGrowingList withAll: (1 to: 10).
	back := (self echoOf: '(list u32)') value: list.
	self assert: (back first: 10) equals: (1 to: 10) asArray.
	self assert: (back allButFirst: 10) asSet asArray equals: #( 0 )
]

{ #category : 'tests' }
WasmComponentValueTest >> testLongList [

	| echo |
	self timeLimit: 1 minute.
	echo := self echoOf: '(list (tuple u32 string))'.
	self assert: echo keeps: { ((1 to: 100000) collect: [ :each |
				 {
					 each.
					 each asString } ]) }
]

{ #category : 'tests' }
WasmComponentValueTest >> testMap [

	| echo |
	echo := self echoOf: '(map string u32)'.
	self assert: echo keeps: {
			Dictionary new.
			{
				('a' -> 1).
				('b' -> 2) } asDictionary }.
	self assert: echo refuses: { ('a' -> 'b') } asDictionary saying: 'key ''a'': ''b'' is not a value of type u32'.
	self assert: echo refuses: { (5 -> 1) } asDictionary saying: '5 is not a value of type string'
]

{ #category : 'tests' }
WasmComponentValueTest >> testMapThatGrows [

	| map back |
	map := WasmGrowingDictionary new.
	map at: 'first' put: 1.
	back := (self echoOf: '(map string u32)') value: map.
	self assert: (back at: 'first') equals: 1.
	self assert: (back at: '1') equals: 0
]

{ #category : 'tests' }
WasmComponentValueTest >> testOption [

	| echo |
	echo := self echoOf: '(option string)'.
	self assert: echo keeps: #( nil 'a' '' ).
	self assert: (echo value: (WasmSome of: 'a')) equals: 'a'.
	self assert: echo refuses: 5 saying: '5 is not a value of type string'
]

{ #category : 'tests' }
WasmComponentValueTest >> testOptionOfAnOption [
	"Here nil alone would not say which of the two is absent."

	| echo |
	echo := self echoOf: '(option (option u8))'.
	self assert: echo keeps: {
			nil.
			(WasmSome of: nil).
			(WasmSome of: 5) }.
	self assert: (echo value: 5) equals: (WasmSome of: 5).
	echo := self echoOf: '(option (option (option u8)))'.
	self assert: echo keeps: {
			nil.
			(WasmSome of: nil).
			(WasmSome of: (WasmSome of: nil)).
			(WasmSome of: (WasmSome of: 5)) }
]

{ #category : 'tests' }
WasmComponentValueTest >> testRecord [

	| echo |
	echo := self echoOfDefined: '(record (field "cell-count" u8) (field "label" string))' named: 'matrix'.
	self assert: echo keeps: { (self matrixFrom: 5) }.
	self assert: (echo value: (self matrixFrom: 5)) keys asArray equals: #( #'cell-count' label ).
	self
		assert: (echo value: {
					 ('label' -> 'a').
					 ('cell-count' -> 5) } asDictionary)
		equals: (self matrixFrom: 5).
	self assert: echo refuses: (self matrixFrom: 256) saying: 'field cell-count: 256 is not a value of type u8'.
	self assert: echo refuses: { (#label -> 'a') } asDictionary saying: 'field cell-count: it is missing'.
	self
		assert: echo
		refuses: ((self matrixFrom: 5)
				 at: #size put: 1;
				 yourself)
		saying: '#size is no field of matrix. There are: cell-count, label.'.
	self assert: echo refuses: #( 5 'a' ) saying: 'is not a value of type matrix'
]

{ #category : 'tests' }
WasmComponentValueTest >> testResult [

	| echo |
	echo := self echoOf: '(result string (error u8))'.
	self assert: echo keeps: {
			(WasmResult ok: 'a').
			(WasmResult failedWith: 3) }.
	self assert: echo refuses: (WasmResult ok: 3) saying: 'ok: 3 is not a value of type string'.
	self assert: echo refuses: (WasmResult failedWith: 'a') saying: 'error: ''a'' is not a value of type u8'.
	self assert: echo refuses: 'a' saying: 'is not a value of type result<string, u8>'
]

{ #category : 'tests' }
WasmComponentValueTest >> testResultWithoutValues [

	| echo |
	echo := self echoOf: '(result)'.
	self assert: echo keeps: {
			WasmResult ok.
			WasmResult failed }.
	self assert: echo refuses: (WasmResult ok: 3) saying: 'ok: 3 is too much: the type has no value here'.
	echo := self echoOf: '(result (error string))'.
	self assert: echo keeps: {
			WasmResult ok.
			(WasmResult failedWith: 'a') }.
	self assert: echo refuses: WasmResult failed saying: 'error: nil is not a value of type string'
]

{ #category : 'tests' }
WasmComponentValueTest >> testString [
	"In each way that a component can keep texts."

	#( 'utf8' 'utf16' 'latin1+utf16' ) do: [ :encoding |
			| echo |
			echo := WasmEchoComponent of: 'string' with: '' encoding: encoding.
			self assert: echo keeps: {
					''.
					'plain'.
					(String with: $a with: (Character value: 233)).
					(String with: $a with: (Character value: 0) with: (Character value: 16r2603)).
					(String with: (Character value: 16r1F600)) }.
			self assert: echo refuses: (String with: (Character value: 16rD800)) saying: 'is not a value of type string'.
			self assert: echo refuses: 5 saying: '5 is not a value of type string' ]
]

{ #category : 'tests' }
WasmComponentValueTest >> testTuple [

	| echo |
	echo := self echoOf: '(tuple u8 string bool)'.
	self assert: echo keeps: { #( 1 'a' true ) }.
	self assert: echo refuses: #( 1 'a' ) saying: 'is not a value of type tuple<u8, string, bool>'.
	self assert: echo refuses: #( 1 'a' 2 ) saying: 'part 3: 2 is not a value of type bool'
]

{ #category : 'tests' }
WasmComponentValueTest >> testVariant [

	| echo |
	echo := self echoOfDefined: '(variant (case "nothing") (case "circle" f64) (case "maybe" (option u8)))' named: 'shape'.
	self assert: echo keeps: {
			#nothing.
			(#circle -> 1.5).
			(#maybe -> nil).
			(#maybe -> 5) }.
	self assert: echo refuses: #circle saying: 'the case circle takes a value of type f64: give an association'.
	self assert: echo refuses: #nothing -> 5 saying: 'the case nothing takes no value'.
	self assert: echo refuses: #circle -> 'a' saying: 'case circle: ''a'' is not a value of type f64'.
	self assert: echo refuses: #square saying: '#square is no case of shape. There are: nothing, circle, maybe.'
]
