"
I hold the sizes of the structures of the C API of Wasmtime, and where their fields begin, in bytes. The classes that read and write this memory use me as a pool of variables.

These numbers can change with the version of Wasmtime, so WasmDownloader class>>#version is the only one that is accepted. A program in C++ made by WasmHeaderCheck, in the package Wasmtime-Development, compares them with the headers of Wasmtime.

Example:

	(WasmLayout classPool at: #ValueSize) >>> 32

A name such as ValueSize is the size of a structure, here wasmtime_val_t. A name such as ValueContent is the place of a field in it. A Vector is any wasm_..._vec_t: how many there are, then their address. A Reference is a wasmtime_anyref_t, a wasmtime_externref_t or a wasmtime_exnref_t. A Continuation is a wasmtime_async_continuation_t.
"
Class {
	#name : 'WasmLayout',
	#superclass : 'SharedPool',
	#classVars : [
		'ContinuationEnvironment',
		'ContinuationFinalizer',
		'ExternContent',
		'ExternSize',
		'FunctionSize',
		'GlobalSize',
		'InstanceSize',
		'LimitsMaximum',
		'LimitsSize',
		'MemorySize',
		'ReferenceSize',
		'TableSize',
		'ValueContent',
		'ValueSize',
		'ValueTypeHeapKind',
		'ValueTypeNullable',
		'ValueTypeSize',
		'VectorData',
		'VectorSize'
	],
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'class initialization' }
WasmLayout class >> initialize [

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
