"
I am the type of the results of WIT: what went well, or what went wrong, each with a value or without. In Pharo a value of mine is a WasmResult.

A function that answers me is easier to use: it answers the value, or signals a WasmResultError with the value of the error.

Example:

	(WasmWitResult ok: WasmWitString new error: nil) printString ""'result<string>'""

Instance variables:
- okType: the type of the value when all went well, or nil for none
- errorType: the same for the error
"
Class {
	#name : 'WasmWitResult',
	#superclass : 'WasmWitType',
	#instVars : [
		'okType',
		'errorType'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitResult class >> ok: aTypeOrNil error: anotherTypeOrNil [

	^ self new
		  okType: aTypeOrNil errorType: anotherTypeOrNil;
		  yourself
]

{ #category : 'reading' }
WasmWitResult class >> readFrom: anAddress with: aReader [

	^ self
		  ok: (aReader typeFrom: #wasmtime_component_result_type_ok with: { anAddress })
		  error: (aReader typeFrom: #wasmtime_component_result_type_err with: { anAddress })
]

{ #category : 'converting' }
WasmWitResult >> answerFrom: anObject [
	"What a function of Pharo answered, as one of my values. Anything but a WasmResult says that all went well."

	(anObject isKindOf: WasmResult) ifTrue: [ ^ anObject ].
	^ WasmResult ok: (okType ifNotNil: [ anObject ])
]

{ #category : 'accessing' }
WasmWitResult >> errorType [

	^ errorType
]

{ #category : 'accessing' }
WasmWitResult >> okType [

	^ okType
]

{ #category : 'initialization' }
WasmWitResult >> okType: aTypeOrNil errorType: anotherTypeOrNil [

	okType := aTypeOrNil.
	errorType := anotherTypeOrNil
]

{ #category : 'comparing' }
WasmWitResult >> parts [

	^ {
		  okType.
		  errorType }
]

{ #category : 'printing' }
WasmWitResult >> printOn: aStream [
	"WIT writes a missing type before the comma as _, and nothing at all when both are missing."

	aStream << 'result'.
	(okType isNil and: [ errorType isNil ]) ifTrue: [ ^ self ].
	aStream << '<'.
	okType ifNil: [ aStream << '_' ] ifNotNil: [ aStream print: okType ].
	errorType ifNotNil: [
			aStream << ', '.
			aStream print: errorType ].
	aStream << '>'
]

{ #category : 'reading' }
WasmWitResult >> readContentAt: anAddress offset: anOffset with: aTransfer [

	| isOk type |
	isOk := (anAddress uint8AtOffset: anOffset) ~= 0.
	type := isOk
		        ifTrue: [ okType ]
		        ifFalse: [ errorType ].
	^ WasmResult
		  isOk: isOk
		  value: (type ifNotNil: [ type readAt: (anAddress pointerAtOffset: anOffset + ResultPayload) offset: 0 with: aTransfer ])
]

{ #category : 'converting' }
WasmWitResult >> valueFrom: anObject [
	"What a function answered, for the one who called it: the value, or a WasmResultError."

	^ anObject valueOrSignal
]

{ #category : 'accessing' }
WasmWitResult >> valueKind [

	^ 19
]

{ #category : 'writing' }
WasmWitResult >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	(anObject isKindOf: WasmResult) ifFalse: [ ^ self refuse: anObject ].
	aTransfer startKind: self valueKind at: anAddress offset: anOffset.
	anAddress uint8AtOffset: anOffset + ComponentValueContent put: anObject isOk asBit.
	[
		aTransfer
			writeBoxOf: anObject value
			asOptional: (anObject isOk
					 ifTrue: [ okType ]
					 ifFalse: [ errorType ])
			to: anAddress
			offset: anOffset + ComponentValueContent + ResultPayload ]
		on: WasmValueError
		do: [ :error |
				error passFrom: (anObject isOk
						 ifTrue: [ 'ok' ]
						 ifFalse: [ 'error' ]) ]
]
