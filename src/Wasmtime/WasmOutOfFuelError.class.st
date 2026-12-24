"
A module used all the fuel that its store had, and was stopped. Give it more with WasmStore>>#fuel:.

Example:

	| store instance |
	store := WasmStore new fuel: 1000; yourself.
	instance := (WasmModule fromText: '(module (func (export ""f"") (loop (br 0))))') instantiateIn: store.
	[ (instance at: 'f') value ] on: WasmOutOfFuelError do: [ :error | store fuel ] ""0""
"
Class {
	#name : 'WasmOutOfFuelError',
	#superclass : 'WasmTrap',
	#category : 'Wasmtime-Errors',
	#package : 'Wasmtime',
	#tag : 'Errors'
}
