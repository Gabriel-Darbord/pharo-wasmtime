"
I load the binding to Wasmtime. My groups:

- Core: the binding
- Examples: three modules of others and two components, used from Pharo
- Development: the checks that are too long or too dangerous for the tests, and the measures
- Tests: the tests, with the packages that they need
- default: Core and Examples

Example:

	Metacello new
		baseline: 'Wasmtime';
		repository: 'github://Gabriel-Darbord/pharo-wasmtime:main/src';
		load
"
Class {
	#name : 'BaselineOfWasmtime',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfWasmtime',
	#package : 'BaselineOfWasmtime'
}

{ #category : 'baselines' }
BaselineOfWasmtime >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Wasmtime';
				package: 'Wasmtime-Examples' with: [ spec requires: #( 'Wasmtime' ) ];
				package: 'Wasmtime-Development' with: [ spec requires: #( 'Wasmtime' 'Wasmtime-Examples' ) ];
				package: 'Wasmtime-Tests' with: [ spec requires: #( 'Wasmtime' 'Wasmtime-Examples' 'Wasmtime-Development' ) ].
			spec
				group: 'Core' with: #( 'Wasmtime' );
				group: 'Examples' with: #( 'Core' 'Wasmtime-Examples' );
				group: 'Development' with: #( 'Core' 'Examples' 'Wasmtime-Development' );
				group: 'Tests' with: #( 'default' 'Development' 'Wasmtime-Tests' );
				group: 'default' with: #( 'Core' 'Examples' );
				group: 'all' with: #( 'default' 'Development' 'Tests' ) ]
]
