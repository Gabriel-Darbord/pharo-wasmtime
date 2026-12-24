"
I send a message for a function of an interface. So an object can answer for a whole interface. The names of the function and of its parameters give the selector:

- log: func(level: string, message: string) is #log:message:
- is-empty: func() -> bool is #isEmpty
- the constructor of a resource blob, with a parameter size, is #newBlob:
- a method of a blob goes to the object that is the blob, with the name of the method alone
- a static function merge of blob, with the parameters left and right, is #blobMerge:right:
- #dropBlob: is sent with the object when the component drops a blob. It can be missing.

Example:

	| type |
	type := (WasmComponent fromText: '(component (import ""log"" (func (param ""level"" string) (param ""message"" string))))') imports at: 'log'.
	(WasmInterfaceMessage selectorFor: type) ""#log:message:""

The component chooses these names. So the methods of Object do not count: a component must not reach #perform: or #instVarAt:put:. All other methods of the object can be reached. Give an object that was made for this.

Instance variables:
- receiver: the object that answers for the interface, or nil for a method of a resource
- selector: the message
"
Class {
	#name : 'WasmInterfaceMessage',
	#superclass : 'Object',
	#instVars : [
		'receiver',
		'selector'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'converting' }
WasmInterfaceMessage class >> camelCase: aName [
	"In WIT a name has its words between hyphens."

	| words |
	words := aName substrings: '-'.
	^ String streamContents: [ :stream |
			  stream << words first.
			  words allButFirst do: [ :each | stream << each capitalized ] ]
]

{ #category : 'instance creation' }
WasmInterfaceMessage class >> for: aFunctionType to: anObject [
	"What a function of an interface sends to the object that answers for this interface. A method of a resource goes to the resource itself."

	^ self new
		  receiver: (aFunctionType isMethod ifFalse: [ anObject ]) selector: (self selectorFor: aFunctionType);
		  yourself
]

{ #category : 'instance creation' }
WasmInterfaceMessage class >> forEndOf: aResourceName to: anObject [
	"What is sent with an object when a component drops it: #dropBlob: for a blob."

	^ self new
		  receiver: anObject selector: ((self camelCase: 'drop-' , aResourceName) , ':') asSymbol;
		  yourself
]

{ #category : 'converting' }
WasmInterfaceMessage class >> selectorFor: aFunctionType [
	"Each parameter gives a keyword, the first one with the name of the function:
	log: func(level: string, message: string) gives #log:message:
	[constructor]blob(size: u32) gives #newBlob:
	[method]blob.write: func(bytes: list<u8>, at: u32) gives #write:at:
	[static]blob.merge: func(left: blob, right: blob) gives #blobMerge:right:"

	| first names |
	names := aFunctionType parameterNames.
	aFunctionType isMethod ifTrue: [ names := names allButFirst ].
	first := self camelCase: (self wordsFor: aFunctionType).
	names ifEmpty: [ ^ first asSymbol ].
	^ (String streamContents: [ :stream |
			   stream << first << ':'.
			   names allButFirst do: [ :each | stream << (self camelCase: each) << ':' ] ]) asSymbol
]

{ #category : 'private' }
WasmInterfaceMessage class >> wordsFor: aFunctionType [

	aFunctionType isConstructor ifTrue: [ ^ 'new-' , aFunctionType resourceName ].
	aFunctionType isStatic ifTrue: [
			^ '-' join: {
					  aFunctionType resourceName.
					  aFunctionType shortName } ].
	^ aFunctionType shortName
]

{ #category : 'testing' }
WasmInterfaceMessage >> isUnderstood [
	"Whether the object has a method for me. For a resource, only the object that comes later can tell."

	^ receiver isNil or: [ self isUnderstoodBy: receiver ]
]

{ #category : 'testing' }
WasmInterfaceMessage >> isUnderstoodBy: anObject [
	"The component chooses the names of the functions that it needs. So what every object understands does not count: it must not reach #perform: or #instVarAt:put:."

	| method |
	method := (anObject class lookupSelector: selector) ifNil: [ ^ false ].
	^ (Object includesBehavior: method methodClass) not
]

{ #category : 'accessing' }
WasmInterfaceMessage >> numArgs [

	^ selector numArgs + (receiver ifNil: [ 1 ] ifNotNil: [ 0 ])
]

{ #category : 'initialization' }
WasmInterfaceMessage >> receiver: anObjectOrNil selector: aSymbol [

	receiver := anObjectOrNil.
	selector := aSymbol
]

{ #category : 'accessing' }
WasmInterfaceMessage >> selector [

	^ selector
]

{ #category : 'private' }
WasmInterfaceMessage >> sendTo: anObject with: aCollection [
	"To an object that is a resource, and was not checked before."

	(self isUnderstoodBy: anObject) ifFalse: [
		^ anObject doesNotUnderstand: (Message selector: selector arguments: aCollection asArray) ].
	^ anObject perform: selector withArguments: aCollection asArray
]

{ #category : 'evaluating' }
WasmInterfaceMessage >> valueWithArguments: aCollection [

	^ receiver
		  ifNil: [ self sendTo: aCollection first with: aCollection allButFirst ]
		  ifNotNil: [ receiver perform: selector withArguments: aCollection asArray ]
]
