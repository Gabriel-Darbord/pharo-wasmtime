"
I run the tests that Wasmtime itself has for components, the files of tests/misc_testsuite/component-model in https://github.com/bytecodealliance/wasmtime, at the version that this library needs.

Example, for the files of a folder:

	| folder suite |
	folder := FileLocator temp / 'wasm-suite'.
	folder ensureCreateDirectory.
	suite := WasmComponentRegressionSuite new.
	suite runFilesIn: folder.
	suite report
"
Class {
	#name : 'WasmComponentRegressionSuite',
	#superclass : 'WasmComponentSuite',
	#category : 'Wasmtime-Development-Suite',
	#package : 'Wasmtime-Development',
	#tag : 'Suite'
}

{ #category : 'accessing' }
WasmComponentRegressionSuite class >> acceptedFailures [

	^ {
		  {
			  'component model async feature'.
			  self asynchronousReason.
			  {
				  ('resources.wast' -> 2).
				  ('thread-transparency/blocks.wast' -> 1).
				  ('thread-transparency/reentrancy.wast' -> 1) } }.
		  {
			  'fixed-length lists feature'.
			  (self missingReasonFor: 'lists with a fixed length').
			  { ('fixed_length_lists.wast' -> 1) } }.
		  {
			  'error-context feature'.
			  (self missingReasonFor: 'error-context').
			  { ('error-context-trap-in-post-return.wast' -> 1) } }.
		  {
			  '`cm-gc` feature'.
			  (self missingReasonFor: 'components with garbage collection').
			  {
				  ('gc/bool.wast' -> 6).
				  ('gc/char.wast' -> 6).
				  ('gc/empty.wast' -> 3).
				  ('gc/enum.wast' -> 5).
				  ('gc/flags.wast' -> 4).
				  ('gc/floats.wast' -> 6).
				  ('gc/integers.wast' -> 30) } }.
		  {
			  '`cm64` feature'.
			  (self missingReasonFor: 'components with 64-bit memories').
			  {
				  ('memory64.wast' -> 1).
				  ('strings-memory64.wast' -> 3) } }.
		  {
			  'fuel allocated for hostcalls'.
			  'needs another limit for the values of a call, which the C API cannot set'.
			  {
				  ('big-strings.wast' -> 22).
				  ('hostcall-fuel-strings.wast' -> 3) } }.
		  {
			  'store handle limit exceeded'.
			  'needs another limit for the number of resources, which the C API cannot set'.
			  {
				  ('handle-table-limit-raised.wast' -> 1).
				  ('handle-table-limit.wast' -> 3) } }.
		  {
			  'expected WasmLinkError, got nothing'.
			  'is refused by the command and accepted here: any object of Pharo can be a resource, and an empty interface needs nothing'.
			  {
				  ('import.wast' -> 1).
				  ('instance.wast' -> 6).
				  ('resources.wast' -> 3) } }.
		  {
			  'the module reexport.m2'.
			  'needs a module that an instance exports, which the C API cannot give'.
			  { ('modules.wast' -> 1) } }.
		  {
			  'expected an Array(2143289345)'.
			  'expects the bits inside a NaN, which WIT does not promise and a Float of 32 bits loses in Pharo'.
			  { ('types.wast' -> 1) } } }
]

{ #category : 'accessing' }
WasmComponentRegressionSuite class >> address [

	^ 'https://github.com/bytecodealliance/wasmtime.git'
]

{ #category : 'accessing' }
WasmComponentRegressionSuite class >> commandDifferences [
	"The command wasmtime has no interface named wasmtime. Its own test program has one, and so do the scripts here."

	^ #( 'issue-15332.wast' )
]

{ #category : 'accessing' }
WasmComponentRegressionSuite class >> commit [
	"The one of the tag v52.0.1."

	^ 'f2806c6e85233af950703a0b7df4a804458563ed'
]

{ #category : 'accessing' }
WasmComponentRegressionSuite class >> features [
	"The files say themselves what they need."

	^ #(  )
]

{ #category : 'accessing' }
WasmComponentRegressionSuite class >> folder [

	^ 'tests/misc_testsuite/component-model'
]
