"
A module did something that WebAssembly does not allow, and was stopped: it read outside its memory, divided by zero, or recursed without an end. The image is safe, and the instance can be called again. What the module had changed in its memory before stays changed.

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
	"The kinds of traps, each at the place that its number in C gives it, and how to say it. The header wasmtime/trap.h has more of them, which only the component model uses."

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

{ #category : 'instance creation' }
WasmTrap class >> forCode: aNumber frames: aCollection [

	| names |
	names := self codes at: aNumber + 1 ifAbsent: [
			         {
				         ('code' , aNumber asString) asSymbol.
				         ('the module trapped with the code ' , aNumber asString) } ].
	^ (names first = #outOfFuel
		   ifTrue: [ WasmOutOfFuelError ]
		   ifFalse: [ self ]) new
		  code: names first text: names second frames: aCollection;
		  yourself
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
