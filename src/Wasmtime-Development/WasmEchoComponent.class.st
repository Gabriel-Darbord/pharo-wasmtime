"
I am a component that gives back what it gets, for one type of WIT. The component does not look at the value: it only has it in its memory, in the form that the component model defines. So what comes back shows whether Pharo writes and reads this form well.

Example:

	(WasmEchoComponent of: '(list string)') value: #('a' 'b') ""#('a' 'b')""

A record, a variant, an enum and flags need a name in WIT. #of:with: takes the text that defines it:

	| echo |
	echo := WasmEchoComponent of: '$point' with: '(type $p (record (field ""x"" s32) (field ""y"" s32))) (export $point ""point"" (type $p))'.
	(echo value: { #x -> 1. #y -> 2 } asOrderedDictionary) at: #y ""2""

Up to 16 numbers of the arguments are given to a function directly. So 16 others come before the value, and it goes to the memory together with them, 128 bytes after the beginning. The function answers this place. A value with a second one beside it is never small enough to be answered directly.

Instance variables:
- function: the WasmComponentFunction
"
Class {
	#name : 'WasmEchoComponent',
	#superclass : 'Object',
	#instVars : [
		'function'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'instance creation' }
WasmEchoComponent class >> of: aType [
	"The type is in the text form of WebAssembly, such as '(option u8)'."

	^ self of: aType with: ''
]

{ #category : 'instance creation' }
WasmEchoComponent class >> of: aType with: someDefinitions [

	^ self of: aType with: someDefinitions encoding: 'utf8'
]

{ #category : 'instance creation' }
WasmEchoComponent class >> of: aType with: someDefinitions encoding: anEncoding [
	"The encoding of the texts in the memory of the component: utf8, utf16 or latin1+utf16."

	^ self new
		  function: ((WasmComponent fromText: (self textFor: aType with: someDefinitions encoding: anEncoding)) instantiate at: 'echo');
		  yourself
]

{ #category : 'private' }
WasmEchoComponent class >> textFor: aType with: someDefinitions encoding: anEncoding [
	"The memory is given out from its beginning to its end, and is free again after each call."

	^ '(component
	{2}
	(core module $code
		(memory (export "memory") 1)
		(global $free (mut i32) (i32.const 1024))
		(func (export "realloc") (param $old i32) (param $oldSize i32) (param $align i32) (param $size i32) (result i32)
			(local $new i32)
			(local.set $new (i32.and
				(i32.add (global.get $free) (i32.sub (local.get $align) (i32.const 1)))
				(i32.sub (i32.const 0) (local.get $align))))
			(global.set $free (i32.add (local.get $new) (local.get $size)))
			(if (i32.gt_u (global.get $free) (i32.mul (memory.size) (i32.const 65536)))
				(then (if (i32.eq (i32.const -1)
					(memory.grow (i32.add (i32.const 1) (i32.shr_u (local.get $size) (i32.const 16)))))
					(then unreachable))))
			(memory.copy (local.get $new) (local.get $old)
				(select (local.get $oldSize) (local.get $size) (i32.lt_u (local.get $oldSize) (local.get $size))))
			(local.get $new))
		(func (export "echo") (param i32) (result i32) (i32.add (local.get 0) (i32.const 128)))
		(func (export "free") (param i32) (global.set $free (i32.const 1024))))
	(core instance $code (instantiate $code))
	(func (export "echo") {4} (param "value" (tuple {1} u8)) (result (tuple {1} u8))
		(canon lift (core func $code "echo") string-encoding={3}
			(memory (core memory $code "memory"))
			(realloc (core func $code "realloc"))
			(post-return (core func $code "free")))))' format: {
			  aType.
			  someDefinitions.
			  anEncoding.
			  (' ' join: ((1 to: 16) collect: [ :index | '(param "p{1}" u64)' format: { index } ])) }
]

{ #category : 'initialization' }
WasmEchoComponent >> function: aFunction [

	function := aFunction
]

{ #category : 'accessing' }
WasmEchoComponent >> type [
	"The WasmWitType of my values."

	^ function type resultType elements first
]

{ #category : 'evaluating' }
WasmEchoComponent >> value: anObject [
	"The object after its way to the component and back."

	| arguments |
	arguments := (Array new: 16 withAll: 0) copyWith: {
			             anObject.
			             1 }.
	^ (function valueWithArguments: arguments) first
]
