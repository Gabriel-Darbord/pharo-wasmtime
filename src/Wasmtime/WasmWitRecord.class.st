"
I am the type of the records of WIT. In Pharo a value of mine is an OrderedDictionary with a symbol for each field. I take any dictionary that has exactly my fields, with strings or symbols as keys.

Example:

	(WasmWitRecord of: { #name -> WasmWitString new. #isOpen -> WasmWitBoolean new }) definition ""'record { name: string, isOpen: bool }'""

Instance variables:
- fieldNames: an array of symbols
- fieldTypes: an array of WasmWitType
"
Class {
	#name : 'WasmWitRecord',
	#superclass : 'WasmWitDefinedType',
	#instVars : [
		'fieldNames',
		'fieldTypes'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Interfaces',
	#package : 'Wasmtime',
	#tag : 'Interfaces'
}

{ #category : 'instance creation' }
WasmWitRecord class >> of: someAssociations [
	"The name of each field, a symbol, with its type."

	^ self new
		  fields: someAssociations;
		  yourself
]

{ #category : 'reading' }
WasmWitRecord class >> readFrom: anAddress with: aReader [

	^ self of:
		  (aReader
			   namedTypesOf: anAddress
			   count: #wasmtime_component_record_type_field_count
			   nth: #wasmtime_component_record_type_field_nth)
]

{ #category : 'accessing' }
WasmWitRecord >> fieldNames [

	^ fieldNames
]

{ #category : 'accessing' }
WasmWitRecord >> fieldTypes [

	^ fieldTypes
]

{ #category : 'initialization' }
WasmWitRecord >> fields: someAssociations [

	fieldNames := someAssociations collect: [ :each | each key ].
	fieldTypes := someAssociations collect: [ :each | each value ]
]

{ #category : 'accessing' }
WasmWitRecord >> keyword [

	^ 'record'
]

{ #category : 'comparing' }
WasmWitRecord >> parts [

	^ {
		  fieldNames.
		  fieldTypes }
]

{ #category : 'printing' }
WasmWitRecord >> printPartsOn: aStream [

	fieldNames with: fieldTypes do: [ :fieldName :type |
			fieldName == fieldNames first ifFalse: [ aStream << ', ' ].
			aStream << fieldName << ': '.
			aStream print: type ]
]

{ #category : 'reading' }
WasmWitRecord >> readContentAt: anAddress offset: anOffset with: aTransfer [
	"The fields are in the order of the type."

	| entries record |
	entries := anAddress pointerAtOffset: anOffset + VectorData.
	record := OrderedDictionary new: fieldNames size.
	fieldNames withIndexDo: [ :fieldName :index |
			record
				at: fieldName
				put: ((fieldTypes at: index) readAt: entries offset: index - 1 * RecordEntrySize + RecordEntryValue with: aTransfer) ].
	^ record
]

{ #category : 'private' }
WasmWitRecord >> refuseMissing: aType [
	"Also for an option: a forgotten field and a misspelled one look the same."

	WasmValueError signalReason: ('it is missing, and needs a value of type {1}.' format: { aType })
]

{ #category : 'accessing' }
WasmWitRecord >> valueKind [

	^ 14
]

{ #category : 'writing' }
WasmWitRecord >> write: anObject to: anAddress offset: anOffset with: aTransfer [

	| entries |
	anObject isDictionary ifFalse: [ ^ self refuse: anObject ].
	anObject keysDo: [ :key | self placeOf: key in: fieldNames of: 'field' ].
	entries := aTransfer
		           newVector: #wasmtime_component_valrecord_new_uninit
		           of: fieldNames size
		           kind: self valueKind
		           at: anAddress
		           offset: anOffset.
	fieldNames withIndexDo: [ :fieldName :index |
			| start |
			start := index - 1 * RecordEntrySize.
			[
				aTransfer writeText: fieldName to: entries offset: start.
				(fieldTypes at: index)
					write: (anObject at: fieldName ifAbsent: [ self refuseMissing: (fieldTypes at: index) ])
					to: entries
					offset: start + RecordEntryValue
					with: aTransfer ]
				on: WasmValueError
				do: [ :error | error passFrom: 'field ' , fieldName ] ]
]
