"
I let a module trap in each way that a program can, to see whether the VM lives. When it does not, nothing of Pharo is left to tell it. So I am run by another VM, which WasmSurvivalTest starts.

Example, safe everywhere:

	WasmSurvivalCheck new run

The other one can end the VM. Only run it in an image that you can lose:

	WasmSurvivalCheck new runWithSignals
"
Class {
	#name : 'WasmSurvivalCheck',
	#superclass : 'Object',
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'accessing' }
WasmSurvivalCheck >> codeOf: aFunctionName [

	^ (aFunctionName copyUpTo: Character space) asSymbol
]

{ #category : 'private' }
WasmSurvivalCheck >> expectedCodes [
	"The code is the first word of the name of the function."

	^ self moduleText lines
		  select: [ :each | each includesSubstring: '(export' ]
		  thenCollect: [ :each | self codeOf: (each splitOn: $") second ]
]

{ #category : 'private' }
WasmSurvivalCheck >> moduleText [
	"One function for each way to trap. Its name begins with the code of the trap."

	^ '(module
	(memory 1)
	(data $data "four")
	(table $empty 1 funcref)
	(table $filled 1 funcref)
	(elem (table $filled) (i32.const 0) func $unreachable)
	(elem $functions func $unreachable)
	(type $number (func (result i32)))
	(type $pair (struct (field i32)))
	(type $list (array (mut i32)))
	(func $unreachable (export "unreachable") unreachable)
	(func (export "memoryOutOfBounds") (drop (i32.load (i32.const 65536))))
	(func (export "memoryOutOfBounds last byte") (drop (i64.load (i32.const 65529))))
	(func (export "memoryOutOfBounds offset") (drop (i32.load8_u offset=0xffffffff (i32.const -1))))
	(func (export "memoryOutOfBounds store") (i32.store (i32.const -4) (i32.const 1)))
	(func (export "memoryOutOfBounds vector") (drop (v128.load (i32.const 65521))))
	(func (export "memoryOutOfBounds fill") (memory.fill (i32.const 65535) (i32.const 1) (i32.const 2)))
	(func (export "memoryOutOfBounds copy") (memory.copy (i32.const 0) (i32.const 65535) (i32.const 2)))
	(func (export "memoryOutOfBounds init") (memory.init $data (i32.const 0) (i32.const 0) (i32.const 5)))
	(func (export "tableOutOfBounds") (drop (table.get $empty (i32.const 7))))
	(func (export "tableOutOfBounds set") (table.set $empty (i32.const -1) (ref.null func)))
	(func (export "tableOutOfBounds fill") (table.fill $empty (i32.const 0) (ref.null func) (i32.const 2)))
	(func (export "tableOutOfBounds copy") (table.copy $empty $filled (i32.const 0) (i32.const 1) (i32.const 1)))
	(func (export "tableOutOfBounds init") (table.init $empty $functions (i32.const 0) (i32.const 0) (i32.const 2)))
	(func (export "tableOutOfBounds call") (drop (call_indirect $empty (type $number) (i32.const 1))))
	(func (export "indirectCallToNull") (drop (call_indirect $empty (type $number) (i32.const 0))))
	(func (export "badSignature") (drop (call_indirect $filled (type $number) (i32.const 0))))
	(func (export "integerOverflow") (drop (i32.div_s (i32.const 0x80000000) (i32.const -1))))
	(func (export "integerOverflow i64") (drop (i64.div_s (i64.const 0x8000000000000000) (i64.const -1))))
	(func (export "integerOverflow float") (drop (i32.trunc_f64_s (f64.const 1e300))))
	(func (export "integerDivisionByZero") (drop (i64.rem_u (i64.const 1) (i64.const 0))))
	(func (export "integerDivisionByZero i32") (drop (i32.div_s (i32.const 1) (i32.const 0))))
	(func (export "badConversionToInteger") (drop (i32.trunc_f32_s (f32.const nan))))
	(func (export "nullReference") (drop (ref.as_non_null (ref.null func))))
	(func (export "nullReference function") (drop (call_ref $number (ref.null $number))))
	(func (export "nullReference structure") (drop (struct.get $pair 0 (ref.null $pair))))
	(func (export "nullReference array") (drop (array.get $list (ref.null $list) (i32.const 0))))
	(func (export "nullReference integer") (drop (i31.get_s (ref.null i31))))
	(func (export "arrayOutOfBounds") (drop (array.get $list (array.new_default $list (i32.const 3)) (i32.const 3))))
	(func (export "castFailure") (drop (ref.cast (ref $pair) (array.new_default $list (i32.const 1)))))
	(func $deep (export "stackOverflow") (call $deep)))'
]

{ #category : 'running' }
WasmSurvivalCheck >> run [
	"Answer the codes of the traps that came back."

	^ self runOn: WasmEngine default
]

{ #category : 'running' }
WasmSurvivalCheck >> runOn: anEngine [

	| instance |
	instance := (WasmModule fromBytes: (WasmModule bytesFromText: self moduleText) engine: anEngine) instantiate.
	^ instance names collect: [ :name |
			  [ (instance at: name) value ]
				  on: WasmTrap
				  do: [ :trap | trap code ] ]
]

{ #category : 'running' }
WasmSurvivalCheck >> runWithSignals [
	"First the safe engine, as in an image where the binding was used. Then the one that needs the signals of the processor. On macOS the VM ends at the first read outside the memory."

	self run.
	^ self runOn: (WasmEngine on: WasmRuntime current configuration: WasmSignalConfiguration new)
]
