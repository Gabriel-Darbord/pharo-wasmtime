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

{ #category : 'private' }
WasmSurvivalCheck >> expectedCodes [

	^ #( unreachable memoryOutOfBounds tableOutOfBounds indirectCallToNull badSignature integerOverflow integerDivisionByZero
	     badConversionToInteger nullReference stackOverflow )
]

{ #category : 'private' }
WasmSurvivalCheck >> moduleText [
	"One function for each trap, with its name."

	^ '(module
	(memory 1)
	(table $empty 1 funcref)
	(table $filled 1 funcref)
	(elem (table $filled) (i32.const 0) func $unreachable)
	(type $number (func (result i32)))
	(func $unreachable (export "unreachable") unreachable)
	(func (export "memoryOutOfBounds") (drop (i32.load (i32.const 65536))))
	(func (export "tableOutOfBounds") (drop (table.get $empty (i32.const 7))))
	(func (export "indirectCallToNull") (drop (call_indirect $empty (type $number) (i32.const 0))))
	(func (export "badSignature") (drop (call_indirect $filled (type $number) (i32.const 0))))
	(func (export "integerOverflow") (drop (i32.div_s (i32.const 0x80000000) (i32.const -1))))
	(func (export "integerDivisionByZero") (drop (i64.rem_u (i64.const 1) (i64.const 0))))
	(func (export "badConversionToInteger") (drop (i32.trunc_f32_s (f32.const nan))))
	(func (export "nullReference") (drop (ref.as_non_null (ref.null func))))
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
