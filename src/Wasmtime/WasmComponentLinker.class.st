"
I give a component what it needs, and make the instance. First I look for everything in the WasmComponentImports, and signal one WasmLinkError that names all that is missing. Then I define it in C.

Example, as a WasmComponentImports does it:

	| given |
	given := WasmComponentImports in: WasmStore new.
	(WasmComponentLinker for: (WasmComponent fromText: '(component)') with: given) instantiate

Instance variables:
- imports: the WasmComponentImports
- store: the WasmStore where the instance will live
- library: the WasmLibrary
- component: the WasmComponent
- droppers: for each WasmWitResource that Pharo gives, what to evaluate when the component drops an object
- missing: the names of what nobody gave
"
Class {
	#name : 'WasmComponentLinker',
	#superclass : 'Object',
	#instVars : [
		'imports',
		'store',
		'library',
		'component',
		'droppers',
		'missing'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'instance creation' }
WasmComponentLinker class >> for: aComponent with: someImports [

	^ self new
		  component: aComponent imports: someImports;
		  yourself
]

{ #category : 'private' }
WasmComponentLinker >> checkMissing [

	missing ifEmpty: [ ^ self ].
	WasmLinkError signal: ('The component needs what it was not given: {1}. Use #instantiateWith: to give it{2}.' format: {
				 (', ' join: missing).
				 ((missing anySatisfy: [ :each | each beginsWith: 'wasi:' ])
					  ifTrue: [ ', or #run: for a WASI program' ]
					  ifFalse: [ '' ]) })
]

{ #category : 'initialization' }
WasmComponentLinker >> component: aComponent imports: someImports [

	component := aComponent.
	imports := someImports.
	store := imports store.
	library := store library
]

{ #category : 'defining' }
WasmComponentLinker >> define: someDefinitions on: anAddress [
	"The address is a new wasmtime_component_linker_instance_t. It must be gone before the outer one is used again."

	[ someDefinitions keysAndValuesDo: [ :name :each | each defineOn: anAddress at: name for: self ] ] ensure: [
		library call: #wasmtime_component_linker_instance_delete with: { anAddress } ]
]

{ #category : 'defining' }
WasmComponentLinker >> defineFunction: aHostFunction on: anAddress at: aName [
	"The linker keeps the callback, and the ticket that finds the function."

	library withCString: aName do: [ :text |
			library check: #wasmtime_component_linker_instance_add_func_async with: {
					anAddress.
					text.
					aName utf8Encoded size.
					(store runtime callbackNamed: #componentCall).
					(store addHostFunction: aHostFunction).
					ExternalAddress null } ]
]

{ #category : 'defining' }
WasmComponentLinker >> defineInterface: someDefinitions on: anAddress at: aName [

	| address |
	address := library withCString: aName do: [ :text |
			           library allocate: 8 during: [ :result |
					           library check: #wasmtime_component_linker_instance_add_instance with: {
							           anAddress.
							           text.
							           aName utf8Encoded size.
							           result }.
					           result pointerAtOffset: 0 ] ].
	self define: someDefinitions on: address
]

{ #category : 'defining' }
WasmComponentLinker >> defineModule: aModule on: anAddress at: aName [

	library withCString: aName do: [ :text |
			library check: #wasmtime_component_linker_instance_add_module with: {
					anAddress.
					text.
					aName utf8Encoded size.
					aModule address } ]
]

{ #category : 'defining' }
WasmComponentLinker >> defineResource: aResource on: anAddress at: aName [
	"C tells the resource by its number, and calls Pharo when a component drops an object."

	| type |
	type := library call: #wasmtime_component_resource_type_new_host with: { aResource number }.
	[
		library withCString: aName do: [ :text |
				library check: #wasmtime_component_linker_instance_add_resource with: {
						anAddress.
						text.
						aName utf8Encoded size.
						type.
						(store runtime callbackNamed: #drop).
						(store runtime ticketFor: 0 in: store number).
						ExternalAddress null } ] ] ensure: [ library call: #wasmtime_component_resource_type_delete with: { type } ]
]

{ #category : 'defining' }
WasmComponentLinker >> defineSystemOn: aLinker [
	"All of WASI 0.2. My own definitions come after it, and take the place of some."

	imports usesSystem ifFalse: [ ^ self ].
	library check: #wasmtime_component_linker_add_wasip2_async with: { aLinker }.
	library call: #wasmtime_component_linker_allow_shadowing with: {
			aLinker.
			1 }
]

{ #category : 'looking up' }
WasmComponentLinker >> definitionsOf: someItems from: aGivenInterface [
	"What defines each item that needs it, by name. The names of types need nothing."

	| definitions |
	definitions := OrderedDictionary new.
	someItems keysAndValuesDo: [ :name :item |
		(item definitionNamed: name from: aGivenInterface for: self) ifNotNil: [ :definition | definitions at: name put: definition ] ].
	^ definitions
]

{ #category : 'looking up' }
WasmComponentLinker >> dropper: aBlockOrNil for: aResource [
	"Several interfaces can show the same resource. The first one that says something about its end decides."

	aBlockOrNil ifNotNil: [ droppers at: aResource ifAbsentPut: [ aBlockOrNil ] ]
]

{ #category : 'accessing' }
WasmComponentLinker >> droppers [
	"For each WasmWitResource that Pharo gives, what to evaluate when a component drops an object."

	^ droppers
]

{ #category : 'initialization' }
WasmComponentLinker >> initialize [

	super initialize.
	droppers := IdentityDictionary new.
	missing := OrderedCollection new
]

{ #category : 'instantiating' }
WasmComponentLinker >> instantiate [
	"First I look for everything that the component needs. Only when nothing is missing, C gets it. The linker of C is made for this instance alone."

	| definitions linker |
	definitions := self definitionsOf: component imports from: imports.
	self checkMissing.
	linker := WasmHandle new.
	store runtime
		keep: linker
		at: (library call: #wasmtime_component_linker_new with: { store engine address })
		releasedBy: #wasmtime_component_linker_delete
		named: 'linker'
		for: self.
	^ [
		  self defineSystemOn: linker address.
		  self define: definitions on: (library call: #wasmtime_component_linker_root with: { linker address }).
		  (WasmComponentInstantiation
			   of: component
			   in: store
			   linker: linker address
			   droppers: droppers) run ] ensure: [ linker release ]
]

{ #category : 'testing' }
WasmComponentLinker >> isOfSystem: anInterfaceName [
	"Whether Wasmtime itself has the interface for me. It does not have wasi:http."

	^ imports usesSystem and: [
			  #( 'wasi:cli/' 'wasi:clocks/' 'wasi:filesystem/' 'wasi:io/' 'wasi:random/' 'wasi:sockets/' ) anySatisfy: [ :each |
				  anInterfaceName beginsWith: each ] ]
]

{ #category : 'looking up' }
WasmComponentLinker >> miss: aString [
	"Remember it for the error, which says all that is missing at once."

	missing add: aString.
	^ nil
]

{ #category : 'accessing' }
WasmComponentLinker >> store [

	^ store
]
