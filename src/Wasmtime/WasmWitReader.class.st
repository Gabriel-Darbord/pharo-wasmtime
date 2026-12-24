"
I read what a component needs and gives from C, and make the WasmWitItem objects for it.

C has no names for types: a record is the list of its fields wherever it is used. But an interface exports its types under their names, before the functions that use them. So I remember these, and use the same object again for an equal type.

A resource is found again by its identity, which only C knows.

Example, as WasmComponent does it:

	| component |
	component := WasmComponent fromText: '(component (import ""log"" (func (param ""message"" string))))'.
	(WasmWitReader read: component) first keys ""an array with 'log'""

Instance variables:
- engine: the WasmEngine of the component
- library: the WasmLibrary
- resources: for each WasmWitResource, its wasmtime_component_resource_type_t of C, which is mine to free
- definedTypes: the types that have a name in the interface that I am reading, each as its own key
- isInImports: whether I read what the component needs: a new resource there is one of Pharo
"
Class {
	#name : 'WasmWitReader',
	#superclass : 'Object',
	#instVars : [
		'engine',
		'library',
		'resources',
		'definedTypes',
		'isInImports'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'reading' }
WasmWitReader class >> read: aComponent [
	"What the component needs and what it gives: two ordered dictionaries of WasmWitItem by name."

	^ self new
		  engine: aComponent engine;
		  read: aComponent
]

{ #category : 'reading' }
WasmWitReader >> casesOf: aTypeAddress [
	"The names and the types of the cases of a variant, with nil for a case without a value."

	^ (0 to: (library call: #wasmtime_component_variant_type_case_count with: { aTypeAddress }) - 1) collect: [ :index |
			  library allocate: ComponentTypeSize during: [ :type |
					  library allocate: 1 during: [ :hasValue |
							  self
								  withNameAnd: [ :name :size :unused |
										  library call: #wasmtime_component_variant_type_case_nth with: {
												  aTypeAddress.
												  index.
												  name.
												  size.
												  hasValue.
												  type } ]
								  do: [ :name :unused |
										  name asSymbol -> ((hasValue uint8AtOffset: 0) = 0
											   ifTrue: [ nil ]
											   ifFalse: [ self typeAt: type ]) ] ] ] ]
]

{ #category : 'initialization' }
WasmWitReader >> engine: anEngine [

	engine := anEngine.
	library := engine library
]

{ #category : 'initialization' }
WasmWitReader >> initialize [

	super initialize.
	resources := OrderedCollection new.
	definedTypes := Dictionary new.
	isInImports := false
]

{ #category : 'reading' }
WasmWitReader >> interfaceItemsOf: aTypeAddress [
	"The names of types hold in one interface."

	| outer |
	outer := definedTypes.
	definedTypes := Dictionary new.
	^ [
	  self
		  itemsOf: aTypeAddress
		  count: #wasmtime_component_instance_type_export_count
		  nth: #wasmtime_component_instance_type_export_nth ] ensure: [ definedTypes := outer ]
]

{ #category : 'reading' }
WasmWitReader >> itemOf: anExtern named: aName [
	"The item that a wasmtime_component_extern_t describes. Free it."

	^ library allocate: ComponentItemSize during: [ :item |
			  library call: #wasmtime_component_extern_type with: {
					  anExtern.
					  item }.
			  [ (WasmWitItem kinds at: (item uint8AtOffset: 0) + 1) readFrom: item + ComponentItemContent named: aName with: self ]
				  ensure: [
						  library call: #wasmtime_component_item_delete with: { item }.
						  library call: #wasmtime_component_extern_delete with: { anExtern } ] ]
]

{ #category : 'reading' }
WasmWitReader >> itemsOf: aTypeAddress count: aCountName nth: aName [
	"The parts of a component or of an instance, by name."

	| items |
	items := OrderedDictionary new.
	0
		to: (library call: aCountName with: {
					 aTypeAddress.
					 engine address }) - 1
		do: [ :index |
				self
					withNameAnd: [ :name :size :extern |
							library call: aName with: {
									aTypeAddress.
									engine address.
									index.
									name.
									size.
									extern } ]
					do: [ :name :extern | items at: name put: (self itemOf: extern named: name) ] ].
	^ items
]

{ #category : 'private' }
WasmWitReader >> nameAt: anAddress [
	"A name of WIT is always ASCII: letters, digits and a few signs."

	| size |
	size := anAddress uint64AtOffset: 8.
	size = 0 ifTrue: [ ^ '' ].
	^ WasmText from: ((anAddress pointerAtOffset: 0) copyFrom: 1 to: size)
]

{ #category : 'reading' }
WasmWitReader >> namedTypeAt: anAddress named: aName [
	"A type that an interface exports under a name. C keeps it."

	| type |
	type := self valueTypeAt: anAddress.
	^ definedTypes at: type ifAbsent: [
			  type isDefinedByName ifTrue: [
					  type name: aName.
					  definedTypes at: type put: type ].
			  type ]
]

{ #category : 'reading' }
WasmWitReader >> namedTypesOf: aTypeAddress count: aCountName nth: aName [
	"The names and the types of the fields of a record, or of the parameters of a function: an array of associations."

	^ (0 to: (library call: aCountName with: { aTypeAddress }) - 1) collect: [ :index |
			  library allocate: ComponentTypeSize during: [ :type |
					  self
						  withNameAnd: [ :name :size :unused |
								  library call: aName with: {
										  aTypeAddress.
										  index.
										  name.
										  size.
										  type } ]
						  do: [ :name :unused | name asSymbol -> (self typeAt: type) ] ] ]
]

{ #category : 'reading' }
WasmWitReader >> namesOf: aTypeAddress count: aCountName nth: aName [
	"The names of an enum or of flags, as symbols."

	^ (0 to: (library call: aCountName with: { aTypeAddress }) - 1) collect: [ :index |
			  self
				  withNameAnd: [ :name :size :unused |
						  library call: aName with: {
								  aTypeAddress.
								  index.
								  name.
								  size } ]
				  do: [ :name :unused | name asSymbol ] ]
]

{ #category : 'reading' }
WasmWitReader >> read: aComponent [
	"The imports come first: a resource that is new there is one that Pharo gives."

	| type |
	type := library call: #wasmtime_component_type with: { aComponent address }.
	^ [
		  | imports |
		  isInImports := true.
		  imports := self itemsOf: type count: #wasmtime_component_type_import_count nth: #wasmtime_component_type_import_nth.
		  isInImports := false.
		  {
			  imports.
			  (self itemsOf: type count: #wasmtime_component_type_export_count nth: #wasmtime_component_type_export_nth) } ] ensure: [
			  library call: #wasmtime_component_type_delete with: { type }.
			  self release ]
]

{ #category : 'releasing' }
WasmWitReader >> release [

	resources do: [ :each | library call: #wasmtime_component_resource_type_delete with: { each value } ].
	resources removeAll
]

{ #category : 'reading' }
WasmWitReader >> resourceAt: anAddress [
	"The resource that a wasmtime_component_resource_type_t of C stands for: the one that I met before, or a new one."

	^ resources
		  detect: [ :each |
				  library test: #wasmtime_component_resource_type_equal with: {
						  each value.
						  anAddress } ]
		  ifFound: [ :each | each key ]
		  ifNone: [
				  | resource |
				  resource := isInImports
					              ifTrue: [ WasmWitResource given ]
					              ifFalse: [ WasmWitResource new ].
				  resources add: resource -> (library call: #wasmtime_component_resource_type_clone with: { anAddress }).
				  resource ]
]

{ #category : 'reading' }
WasmWitReader >> singleTypeFrom: aName of: aTypeAddress [
	"The type that a function of C without an answer writes."

	^ library allocate: ComponentTypeSize during: [ :type |
			  library call: aName with: {
					  aTypeAddress.
					  type }.
			  self typeAt: type ]
]

{ #category : 'reading' }
WasmWitReader >> typeAt: anAddress [
	"The type that a wasmtime_component_valtype_t describes. Free it."

	| type |
	type := [ self valueTypeAt: anAddress ] ensure: [ library call: #wasmtime_component_valtype_delete with: { anAddress } ].
	^ definedTypes at: type ifAbsent: [ type ]
]

{ #category : 'reading' }
WasmWitReader >> typeFrom: aName with: arguments [
	"The type that a function of C writes at an address, its last argument. Nil when a function that answers a bool says that there is none."

	^ library allocate: ComponentTypeSize during: [ :type |
			  (library call: aName with: arguments , { type }) = 0
				  ifTrue: [ nil ]
				  ifFalse: [ self typeAt: type ] ]
]

{ #category : 'reading' }
WasmWitReader >> typesOf: aTypeAddress count: aCountName nth: aName [

	^ (0 to: (library call: aCountName with: { aTypeAddress }) - 1) collect: [ :index |
			  self typeFrom: aName with: {
					  aTypeAddress.
					  index } ]
]

{ #category : 'reading' }
WasmWitReader >> valueTypeAt: anAddress [

	| kind |
	kind := anAddress uint8AtOffset: 0.
	^ (WasmWitType classOfKind: kind) readKind: kind from: (anAddress pointerAtOffset: ComponentTypeContent) with: self
]

{ #category : 'private' }
WasmWitReader >> withNameAnd: aFillingBlock do: aBlock [
	"The first block has C fill the address of a name, its size, and the address of something else. The second one gets the name, and that address."

	^ library allocate: 24 during: [ :places |
			  aFillingBlock value: places value: places + 8 value: places + 16.
			  aBlock value: (self nameAt: places) value: (places pointerAtOffset: 16) ]
]
