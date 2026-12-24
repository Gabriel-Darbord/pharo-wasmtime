"
I am the type of the maps of WIT. In Pharo a value of mine is a Dictionary. Maps are new in WIT, and few tools make them yet.

Example:

	(WasmWitMap from: WasmWitString new to: WasmWitBoolean new) printString ""'map<string, bool>'""

Instance variables:
- keyType: the type of the keys
- valueType: the type of the values
"
Class {
	#name : 'WasmWitMap',
	#superclass : 'WasmWitType',
	#instVars : [
		'keyType',
		'valueType'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitMap class >> from: aType to: anotherType [

	^ self new
		  keyType: aType valueType: anotherType;
		  yourself
]

{ #category : 'reading' }
WasmWitMap class >> readFrom: anAddress with: aReader [

	^ self
		  from: (aReader singleTypeFrom: #wasmtime_component_map_type_key of: anAddress)
		  to: (aReader singleTypeFrom: #wasmtime_component_map_type_value of: anAddress)
]

{ #category : 'accessing' }
WasmWitMap >> keyType [

	^ keyType
]

{ #category : 'initialization' }
WasmWitMap >> keyType: aType valueType: anotherType [

	keyType := aType.
	valueType := anotherType
]

{ #category : 'comparing' }
WasmWitMap >> parts [

	^ {
		  keyType.
		  valueType }
]

{ #category : 'printing' }
WasmWitMap >> printOn: aStream [

	aStream << 'map<'.
	aStream print: keyType.
	aStream << ', '.
	aStream print: valueType.
	aStream << '>'
]

{ #category : 'reading' }
WasmWitMap >> readContentAt: anAddress offset: anOffset with: aTransfer [

	| size entries map |
	size := anAddress uint64AtOffset: anOffset.
	entries := anAddress pointerAtOffset: anOffset + VectorData.
	map := Dictionary new: size.
	0 to: size - 1 do: [ :index |
			map
				at: (keyType readAt: entries offset: index * MapEntrySize with: aTransfer)
				put: (valueType readAt: entries offset: index * MapEntrySize + MapEntryValue with: aTransfer) ].
	^ map
]

{ #category : 'accessing' }
WasmWitMap >> valueKind [

	^ 22
]

{ #category : 'accessing' }
WasmWitMap >> valueType [

	^ valueType
]

{ #category : 'writing' }
WasmWitMap >> write: anObject to: anAddress offset: anOffset with: aTransfer [
	"Another process can add entries while I write, and C has a fixed number of places. So I copy the entries first."

	| pairs entries |
	anObject isDictionary ifFalse: [ ^ self refuse: anObject ].
	pairs := Array
		         new: anObject size
		         streamContents: [ :stream | anObject keysAndValuesDo: [ :key :value | stream nextPut: key -> value ] ].
	entries := aTransfer
		           newVector: #wasmtime_component_valmap_new_uninit
		           of: pairs size
		           kind: self valueKind
		           at: anAddress
		           offset: anOffset.
	pairs withIndexDo: [ :pair :index |
			| start |
			start := index - 1 * MapEntrySize.
			[
				keyType
					write: pair key
					to: entries
					offset: start
					with: aTransfer.
				valueType
					write: pair value
					to: entries
					offset: start + MapEntryValue
					with: aTransfer ]
				on: WasmValueError
				do: [ :error | error passFrom: ('key {1}' format: { (pair key printString truncateWithElipsisTo: 40) }) ] ]
]
