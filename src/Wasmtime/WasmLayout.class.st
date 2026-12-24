"
I hold the sizes of the structures of the C API of Wasmtime, and where their fields begin, in bytes. The classes that read and write this memory use me as a pool of variables.

These numbers can change with the version of Wasmtime, so WasmDownloader class>>#version is the only one that is accepted. A program in C++ made by WasmHeaderCheck, in the package Wasmtime-Development, compares them with the headers of Wasmtime.

Example:

	(WasmLayout classPool at: #ValueSize) >>> 32

A name such as ValueSize is the size of a structure, here wasmtime_val_t. A name such as ValueContent is the place of a field in it. A Vector is any wasm_..._vec_t: how many there are, then their address. A Reference is a wasmtime_anyref_t, a wasmtime_externref_t or a wasmtime_exnref_t. A Continuation is a wasmtime_async_continuation_t.

The names with Component are for components: a ComponentValue is a wasmtime_component_val_t, a ComponentType a wasmtime_component_valtype_t, and a ComponentItem a wasmtime_component_item_t. An Entry is what a record or a map holds in its vector.
"
Class {
	#name : 'WasmLayout',
	#superclass : 'SharedPool',
	#classVars : [
		'ComponentFunctionSize',
		'ComponentInstanceSize',
		'ComponentItemContent',
		'ComponentItemSize',
		'ComponentTypeContent',
		'ComponentTypeSize',
		'ComponentValueContent',
		'ComponentValueSize',
		'ContinuationEnvironment',
		'ContinuationFinalizer',
		'ExternContent',
		'ExternSize',
		'FunctionSize',
		'GlobalSize',
		'InstanceSize',
		'LimitsMaximum',
		'LimitsSize',
		'MapEntrySize',
		'MapEntryValue',
		'MemorySize',
		'RecordEntrySize',
		'RecordEntryValue',
		'ReferenceSize',
		'ResultPayload',
		'TableSize',
		'ValueContent',
		'ValueSize',
		'ValueTypeHeapKind',
		'ValueTypeNullable',
		'ValueTypeSize',
		'VariantPayload',
		'VectorData',
		'VectorSize'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'class initialization' }
WasmLayout class >> initialize [

	self
		initializeCore;
		initializeComponents
]

{ #category : 'class initialization' }
WasmLayout class >> initializeComponents [

	ComponentValueSize := 32.
	ComponentValueContent := 8.
	ComponentTypeSize := 16.
	ComponentTypeContent := 8.
	ComponentItemSize := 24.
	ComponentItemContent := 8.
	ComponentFunctionSize := 32.
	ComponentInstanceSize := 16.
	RecordEntrySize := 48.
	RecordEntryValue := 16.
	MapEntrySize := 64.
	MapEntryValue := 32.
	VariantPayload := 16.
	ResultPayload := 8
]

{ #category : 'class initialization' }
WasmLayout class >> initializeCore [

	ValueSize := 32.
	ValueContent := 8.
	ValueTypeSize := 32.
	ValueTypeNullable := 8.
	ValueTypeHeapKind := 16.
	ExternSize := 32.
	ExternContent := 8.
	VectorSize := 16.
	VectorData := 8.
	FunctionSize := 16.
	MemorySize := 24.
	GlobalSize := 24.
	TableSize := 24.
	InstanceSize := 16.
	ReferenceSize := 24.
	ContinuationEnvironment := 8.
	ContinuationFinalizer := 16.
	LimitsSize := 8.
	LimitsMaximum := 4
]
