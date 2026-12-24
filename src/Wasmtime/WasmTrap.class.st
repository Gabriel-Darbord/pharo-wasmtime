"
A module did something that WebAssembly does not allow, and was stopped: it read outside its memory, divided by zero, or recursed without an end. The image is safe, and an instance of a module can be called again. What the module had changed in its memory before stays changed. An instance of a component cannot be called again.

Example:

	| instance |
	instance := (WasmModule fromText: '(module (func (export ""f"") unreachable))') instantiate.
	[ (instance at: 'f') value ]
		on: WasmTrap
		do: [ :trap | trap code ] ""#unreachable""

Instance variables:
- code: a symbol for the kind of the trap, see WasmTrap class>>#codes
- frames: the WasmFrame of the module, the innermost first
"
Class {
	#name : 'WasmTrap',
	#superclass : 'WasmError',
	#instVars : [
		'code',
		'frames'
	],
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}

{ #category : 'accessing' }
WasmTrap class >> codes [
	"The kinds of traps, each at the place that its number in C gives it, and how to say it. #componentCodes has those of components."

	^ #( #( stackOverflow 'the module used all its stack' ) #( memoryOutOfBounds 'the module used an address outside its memory' )
	     #( heapMisaligned 'the module used an address that is not aligned' )
	     #( tableOutOfBounds 'the module used an index outside a table' )
	     #( indirectCallToNull 'the module called an empty place of a table' )
	     #( badSignature 'the module called a function of a table with another type' )
	     #( integerOverflow 'the result of the module does not fit in an integer' )
	     #( integerDivisionByZero 'the module divided an integer by zero' )
	     #( badConversionToInteger 'the module converted a float that is not a number to an integer' )
	     #( unreachable 'the module executed the instruction unreachable' )
	     #( interrupt 'the module was interrupted' ) #( outOfFuel 'the module used all its fuel' )
	     #( atomicWaitNonSharedMemory 'the module waited on a memory that is not shared' )
	     #( nullReference 'the module used a null reference' ) #( arrayOutOfBounds 'the module used an index outside an array' )
	     #( allocationTooLarge 'the module asked for an object that is too large' )
	     #( castFailure 'the module cast a reference to a wrong type' ) )
]

{ #category : 'accessing' }
WasmTrap class >> componentCodes [
	"The traps of components by their number in C. The other numbers are for the asynchronous part of the component model, which every engine of this library refuses."

	^ {
		  (17 -> #( cannotEnterComponent 'the component was called again while it was at work, or after an error' )).
		  (23 -> #( cannotLeaveComponent 'the component called out where it is not allowed' )).
		  (25 -> #( invalidChar 'the component gave a character that Unicode does not have' )).
		  (30 -> #( stringOutOfBounds 'the component gave a text that is not inside its memory' )).
		  (31 -> #( listOutOfBounds 'the component gave a list that is not inside its memory' )).
		  (32 -> #( invalidDiscriminant 'the component gave a case that its type does not have' )).
		  (33 -> #( unalignedPointer 'the component gave an address that is not aligned' )).
		  (49 -> #( uncaughtException 'the component threw an exception and did not catch it' )).
		  (55 -> #( hostcallFuelExhausted 'the component gave a value that is too large' )) } asDictionary
]

{ #category : 'instance creation' }
WasmTrap class >> forCode: aNumber frames: aCollection [

	| names |
	names := self codes at: aNumber + 1 ifAbsent: [
			         self componentCodes at: aNumber ifAbsent: [
					         {
						         ('code' , aNumber asString) asSymbol.
						         ('the module trapped with the code ' , aNumber asString) } ] ].
	^ (names first = #outOfFuel
		   ifTrue: [ WasmOutOfFuelError ]
		   ifFalse: [ self ]) new
		  code: names first text: names second frames: aCollection;
		  yourself
]

{ #category : 'instance creation' }
WasmTrap class >> forNativeText: aString frames: aCollection [
	"A trap of which only the text of Wasmtime is known. One that is in no list keeps this text."

	^ self nativeTexts at: aString ifPresent: [ :code | self forCode: code frames: aCollection ] ifAbsent: [
			  self new
				  code: #other text: aString frames: aCollection;
				  yourself ]
]

{ #category : 'accessing' }
WasmTrap class >> nativeTexts [
	"How Wasmtime writes the traps in the text of an error, with their numbers. From crates/environ/src/trap_encoding.rs."

	^ {
		  ('call stack exhausted' -> 0).
		  ('out of bounds memory access' -> 1).
		  ('unaligned atomic' -> 2).
		  ('undefined element: out of bounds table access' -> 3).
		  ('uninitialized element' -> 4).
		  ('indirect call type mismatch' -> 5).
		  ('integer overflow' -> 6).
		  ('integer divide by zero' -> 7).
		  ('invalid conversion to integer' -> 8).
		  ('wasm `unreachable` instruction executed' -> 9).
		  ('interrupt' -> 10).
		  ('all fuel consumed by WebAssembly' -> 11).
		  ('atomic wait on non-shared memory' -> 12).
		  ('null reference' -> 13).
		  ('out of bounds array access' -> 14).
		  ('allocation size too large' -> 15).
		  ('cast failure' -> 16).
		  ('cannot enter component instance' -> 17).
		  ('cannot leave component instance' -> 23).
		  ('invalid `char` bit pattern' -> 25).
		  ('string content out-of-bounds' -> 30).
		  ('list content out-of-bounds' -> 31).
		  ('invalid variant discriminant' -> 32).
		  ('unaligned pointer' -> 33).
		  ('uncaught exception propagated out of component' -> 49).
		  ('too much data is being copied between the host and the guest: fuel allocated for hostcalls has been exhausted' -> 55) }
		  asDictionary
]

{ #category : 'accessing' }
WasmTrap >> code [
	"The kind of the trap, such as #integerDivisionByZero."

	^ code
]

{ #category : 'initialization' }
WasmTrap >> code: aSymbol text: aString frames: aCollection [

	code := aSymbol.
	frames := aCollection.
	self messageText: aString
]

{ #category : 'accessing' }
WasmTrap >> frames [
	"The functions of the module that were running, the innermost first."

	^ frames
]

{ #category : 'inspecting' }
WasmTrap >> inspectionFrames: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Stack of the module'>
	^ aBuilder newTable
		  addColumn: (SpStringTableColumn title: 'Function' evaluated: [ :frame | frame functionName ifNil: [ '' ] ]);
		  addColumn: (SpStringTableColumn title: 'Number' evaluated: [ :frame | frame functionIndex asString ]);
		  addColumn: (SpStringTableColumn title: 'Module' evaluated: [ :frame | frame moduleName ifNil: [ '' ] ]);
		  addColumn: (SpStringTableColumn title: 'Offset' evaluated: [ :frame | frame moduleOffset printStringHex ]);
		  items: frames;
		  yourself
]

{ #category : 'accessing' }
WasmTrap >> messageText [
	"With the function that trapped, which is the first thing to look for."

	^ frames isEmptyOrNil
		  ifTrue: [ super messageText ]
		  ifFalse: [
				  '{1}, in {2}' format: {
						  super messageText.
						  frames first } ]
]
