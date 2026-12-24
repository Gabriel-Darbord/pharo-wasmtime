"
I carry the values of one call between Pharo and a component. The WasmWitType of each value knows how it is written, and I do what they have in common: memory of C, texts and resources.
Example, as a WasmComponentFunctionCall makes me:
	| component instance |
	component := WasmComponent fromText: '(component
		(core module $code (func (export ""next"") (param i32) (result i32) (i32.add (local.get 0) (i32.const 1))))
		(core instance $core (instantiate $code))
		(func (export ""next"") (param ""number"" u32) (result u32) (canon lift (core func $core ""next""))))'.
	instance := component instantiate.
	(instance at: 'next') value: 41 ""42""
A resource needs the store of C. So I only note the resources while the values are written, in the process of the caller, and #settle puts them in their places from the process that runs C.

Instance variables:
- call: the WasmComponentCall
- library: the WasmLibrary
- instance: the WasmComponentInstance whose resources the values can hold, or nil for the values of a function of Pharo
- droppers: for each WasmWitResource that Pharo gives, the block to evaluate when a component drops an object
- pending: the blocks that put the resources in their places
- lent: the WasmResourceHandle of the resources that are lent for the time of the call
- given: the same for those that the call gives away
- numbers: the numbers of the objects of Pharo that are lent for the time of the call
"
Class {
	#name : 'WasmValueTransfer',
	#superclass : 'Object',
	#instVars : [
		'call',
		'library',
		'droppers',
		'instance',
		'pending',
		'lent',
		'given',
		'numbers'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmValueTransfer class >> for: aCall instance: anInstanceOrNil droppers: aDictionary [

	^ self new
		  call: aCall instance: anInstanceOrNil droppers: aDictionary;
		  yourself
]

{ #category : 'initialization' }
WasmValueTransfer >> call: aCall instance: anInstanceOrNil droppers: aDictionary [

	call := aCall.
	library := call store library.
	instance := anInstanceOrNil.
	droppers := aDictionary
]

{ #category : 'initialization' }
WasmValueTransfer >> initialize [

	super initialize.
	pending := OrderedCollection new.
	lent := OrderedCollection new.
	given := OrderedCollection new.
	numbers := OrderedCollection new
]

{ #category : 'writing' }
WasmValueTransfer >> newVector: aName of: aSize kind: aNumber at: anAddress offset: anOffset [
	"Write a value that holds several others, which stay empty for now. Answer the address of the first one. The kind comes first: C can free the value at any moment, with an address or without."

	anAddress uint8AtOffset: anOffset put: aNumber.
	library call: aName with: {
			(anAddress + (anOffset + ComponentValueContent)).
			aSize }.
	^ anAddress pointerAtOffset: anOffset + ComponentValueContent + VectorData
]

{ #category : 'resources' }
WasmValueTransfer >> numberOfObjectAt: anAddress [

	^ library allocate: 8 during: [ :result |
			  | native |
			  library check: #wasmtime_component_resource_any_to_host with: {
					  call store context.
					  anAddress.
					  result }.
			  native := result pointerAtOffset: 0.
			  [ library call: #wasmtime_component_resource_host_rep with: { native } ] ensure: [
				  library call: #wasmtime_component_resource_host_delete with: { native } ] ]
]

{ #category : 'resources' }
WasmValueTransfer >> putObject: anObject asHandle: aHandle to: anAddress [
	"The component gets a number, and C calls Pharo with it when the component drops the resource."

	| number native |
	number := call store components
		          addObject: anObject
		          isOwned: aHandle isOwned
		          dropper: (droppers at: aHandle resource ifAbsent: [ nil ]).
	numbers add: number.
	native := library call: #wasmtime_component_resource_host_new with: {
			          aHandle isOwned asBit.
			          number.
			          aHandle resource number }.
	[
		library
			check: #wasmtime_component_resource_host_to_any
			with: {
					call store context.
					native.
					(anAddress + ComponentValueContent) }
			orSignal: WasmLimitError ] ensure: [ library call: #wasmtime_component_resource_host_delete with: { native } ].
	anAddress uint8AtOffset: 0 put: aHandle valueKind
]

{ #category : 'resources' }
WasmValueTransfer >> readHandle: aHandle at: anAddress [
	"The object of Pharo that the resource stands for, or a WasmResource for one of the component."

	aHandle resource isGiven ifTrue: [ ^ self readObjectAt: anAddress isOwned: aHandle isOwned ].
	^ WasmResource in: instance type: aHandle resource at: (library call: #wasmtime_component_resource_any_clone with: { anAddress })
]

{ #category : 'resources' }
WasmValueTransfer >> readObjectAt: anAddress isOwned: aBoolean [
	"C forgets its handle with this. When the component gives the object away, Pharo has it back, and nothing is dropped."

	| components |
	components := call store components.
	^ call evaluateBeside: [
			  | number |
			  number := self numberOfObjectAt: anAddress.
			  aBoolean
				  ifTrue: [ components removeObjectAt: number ]
				  ifFalse: [ components objectAt: number ] ]
]

{ #category : 'resources' }
WasmValueTransfer >> settle [
	"Put the resources in their places. After this the component has those that it was given. When something goes wrong before, #takeBack takes all of them."

	pending do: [ :each | each value ].
	pending := #(  ).
	numbers := numbers reject: [ :each | call store components isOwnedAt: each ].
	given do: [ :each | each release ]
]

{ #category : 'writing' }
WasmValueTransfer >> startKind: aNumber at: anAddress offset: anOffset [
	"Begin a value that has its content somewhere else. C makes a new value without filling all of its memory, so the addresses in it are cleared first. After this, C can free the value at any moment, complete or not."

	ComponentValueContent to: ComponentValueSize - 8 by: 8 do: [ :place | anAddress uint64AtOffset: anOffset + place put: 0 ].
	anAddress uint8AtOffset: anOffset put: aNumber
]

{ #category : 'resources' }
WasmValueTransfer >> takeBack [
	"The call is over, and nothing is lent any more."

	[ lent isEmpty ] whileFalse: [ lent removeLast takeBack ].
	[ numbers isEmpty ] whileFalse: [ call store components removeObjectAt: numbers removeLast ]
]

{ #category : 'reading' }
WasmValueTransfer >> textAt: anAddress offset: anOffset [

	^ library stringOfVector: anAddress + anOffset
]

{ #category : 'resources' }
WasmValueTransfer >> write: anObject asHandle: aHandle to: anAddress offset: anOffset [

	aHandle resource isGiven
		ifTrue: [
				self
					writeObject: anObject
					asHandle: aHandle
					to: anAddress
					offset: anOffset ]
		ifFalse: [
				self
					writeResource: anObject
					asHandle: aHandle
					to: anAddress
					offset: anOffset ]
]

{ #category : 'writing' }
WasmValueTransfer >> writeBoxOf: anObject as: aType to: anAddress offset: anOffset [
	"Write a value in memory of its own, and its address at this place. The memory is there first, so nothing is lost when the object is refused."

	| box |
	box := library call: #wasmtime_component_val_new with: { call future emptyValue }.
	anAddress pointerAtOffset: anOffset put: box.
	aType
		write: anObject
		to: box
		offset: 0
		with: self
]

{ #category : 'writing' }
WasmValueTransfer >> writeBoxOf: anObject asOptional: aTypeOrNil to: anAddress offset: anOffset [
	"Without a type there is no value, and nil says so."

	aTypeOrNil ifNotNil: [
			^ self
				  writeBoxOf: anObject
				  as: aTypeOrNil
				  to: anAddress
				  offset: anOffset ].
	anObject ifNotNil: [
			WasmValueError signalReason:
				('{1} is too much: the type has no value here.' format: { (anObject printString truncateWithElipsisTo: 100) }) ]
]

{ #category : 'resources' }
WasmValueTransfer >> writeObject: anObject asHandle: aHandle to: anAddress offset: anOffset [
	"Any object of Pharo can be a resource that Pharo gives."

	anObject ifNil: [ ^ aHandle refuse: nil ].
	pending add: [ self putObject: anObject asHandle: aHandle to: anAddress + anOffset ]
]

{ #category : 'resources' }
WasmValueTransfer >> writeResource: anObject asHandle: aHandle to: anAddress offset: anOffset [
	"The resource must be one that my component made. While it is lent, it cannot be given away."

	| handle |
	(anObject isKindOf: WasmResource) ifFalse: [ ^ aHandle refuse: anObject ].
	handle := anObject handle.
	(handle isOf: aHandle resource in: instance) ifFalse: [ ^ aHandle refuse: anObject ].
	(handle isOpen not or: [ given includes: handle ]) ifTrue: [
		^ WasmValueError signalReason: 'this resource is closed or was given away.' ].
	aHandle isOwned
		ifTrue: [
				handle isLent ifTrue: [
					^ WasmValueError signalReason: 'this resource is lent to a call that is not over, and cannot be given away.' ].
				given add: handle ]
		ifFalse: [
				handle lend.
				lent add: handle ].
	pending add: [
			anAddress
				pointerAtOffset: anOffset + ComponentValueContent
				put: (library call: #wasmtime_component_resource_any_clone with: { handle address }).
			anAddress uint8AtOffset: anOffset put: aHandle valueKind ]
]

{ #category : 'writing' }
WasmValueTransfer >> writeText: aString to: anAddress offset: anOffset [

	| bytes |
	bytes := aString utf8Encoded asByteArray.
	library withBytes: bytes do: [ :address |
			library call: #wasm_byte_vec_new with: {
					(anAddress + anOffset).
					bytes size.
					address } ]
]
