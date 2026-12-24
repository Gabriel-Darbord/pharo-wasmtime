"
I am a function of Pharo that a component can call. I read the arguments that C gives, evaluate the block, and write what it answers.

Example, as a WasmComponentLinker makes me:

	| type |
	type := (WasmComponent fromText: '(component (import ""log"" (func (param ""message"" string))))') imports at: 'log'.
	WasmComponentHostFunction named: 'log' type: type do: [ :message | message ]

A block that does not take the arguments of the type is refused with a WasmLinkError.

Instance variables:
- name: the name of the function, with the one of its interface, for the errors
- block: a block, or a WasmInterfaceMessage
- type: the WasmWitFunction
- store: the WasmStore of the component
- droppers: for each WasmWitResource that Pharo gives, what to evaluate when the component drops an object
"
Class {
	#name : 'WasmComponentHostFunction',
	#superclass : 'Object',
	#instVars : [
		'name',
		'block',
		'type',
		'store',
		'droppers'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentHostFunction class >> named: aName type: aFunctionType do: aBlock [

	^ self new
		  name: aName type: aFunctionType block: aBlock;
		  yourself
]

{ #category : 'private' }
WasmComponentHostFunction >> checkBlock [

	block numArgs = type parameterTypes size ifFalse: [
			WasmLinkError signal: ('The block for {1} takes {2} arguments, and the type {3} gives it {4}.' format: {
						 name.
						 block numArgs.
						 type.
						 type parameterTypes size }) ]
]

{ #category : 'linking' }
WasmComponentHostFunction >> defineOn: anAddress at: aName for: aLinker [

	store := aLinker store.
	droppers := aLinker droppers.
	aLinker defineFunction: self on: anAddress at: aName
]

{ #category : 'initialization' }
WasmComponentHostFunction >> name: aName type: aFunctionType block: aBlock [

	name := aName.
	type := aFunctionType.
	block := aBlock
]

{ #category : 'values' }
WasmComponentHostFunction >> readArgumentsAt: anAddress caller: aCaller in: aStore [
	"I am called from C, and must be short. The values stay there until I answer, so I read them later."

	^ anAddress
]

{ #category : 'evaluating' }
WasmComponentHostFunction >> valueWithArguments: anAddress [
	"Read the arguments, evaluate the block and write what it answers. Answer the WasmValueTransfer, which #writeResult:to:in: needs. An object that the component dropped before comes first, as in the component."

	| call transfer answer |
	call := store currentCall.
	store components dropObjects.
	transfer := WasmValueTransfer for: call instance: nil droppers: droppers.
	answer := block valueWithArguments: (type readArgumentsAt: anAddress with: transfer).
	type resultType ifNotNil: [ :resultType |
			[
				resultType
					write: (resultType answerFrom: answer)
					to: call future answerValue
					offset: 0
					with: transfer ]
				on: WasmValueError
				do: [ :error | error passFrom: 'the answer for ' , name ] ].
	^ transfer
]

{ #category : 'values' }
WasmComponentHostFunction >> writeResult: aTransfer to: anAddress in: aStore [
	"Move the answer to where C waits for it. C owns it from now on."

	| value |
	aTransfer settle.
	type resultType ifNil: [ ^ self ].
	value := store currentCall future answerValue.
	0 to: ComponentValueSize - 8 by: 8 do: [ :offset |
			anAddress uint64AtOffset: offset put: (value uint64AtOffset: offset).
			value uint64AtOffset: offset put: 0 ]
]
