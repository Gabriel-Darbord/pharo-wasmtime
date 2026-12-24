"
I am the run of a program that is a component, or what a component that is no program gets of the system. The version of WASI is 0.2.

Wasmtime has all functions of WASI for a component. It writes the outputs into a WasmOutputFile each, and I copy them after each slice of the call to where the WasmProgram wants them.

Example:

	| run |
	run := (WasmComponent fromText: '(component
		(import ""wasi:cli/exit@0.2.0"" (instance $exit (export ""exit"" (func (param ""status"" (result))))))
		(core func $exit (canon lower (func $exit ""exit"")))
		(core module $code
			(import """" ""exit"" (func $exit (param i32)))
			(func (export ""run"") (result i32) (call $exit (i32.const 1)) unreachable))
		(core instance $code (instantiate $code (with """" (instance (export ""exit"" (func $exit))))))
		(func $run (result (result)) (canon lift (core func $code ""run"")))
		(instance $run (export ""run"" (func $run)))
		(export ""wasi:cli/run@0.2.0"" (instance $run)))') run: WasmProgram new.
	run status ""1""

Instance variables:
- files: the WasmOutputFile of the two outputs, or none once closed
"
Class {
	#name : 'WasmComponentRun',
	#superclass : 'WasmProgramRun',
	#instVars : [
		'files'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'releasing' }
WasmComponentRun >> close [

	files do: [ :each | each close ].
	files := #(  )
]

{ #category : 'running' }
WasmComponentRun >> copyOutput [

	files do: [ :each | each copyWith: [ :size | self reserve: size ] ]
]

{ #category : 'private' }
WasmComponentRun >> fileFor: aStream with: aFunctionName of: aNativeConfiguration [

	^ WasmOutputFile to: aStream opening: [ :path |
			  store library withCString: path do: [ :text |
					  store library test: aFunctionName with: {
							  aNativeConfiguration.
							  text } ] ]
]

{ #category : 'private' }
WasmComponentRun >> fill: aNativeConfiguration [

	files := {
		         (self fileFor: output with: #wasi_config_set_stdout_file of: aNativeConfiguration).
		         (self fileFor: errorOutput with: #wasi_config_set_stderr_file of: aNativeConfiguration) }
]

{ #category : 'initialization' }
WasmComponentRun >> initialize [

	super initialize.
	files := #(  )
]

{ #category : 'running' }
WasmComponentRun >> runDuring: aBlock [
	"The function of WASI that runs a program answers only whether all went well. An error is the status 1."

	super runDuring: [
			aBlock
				on: WasmResultError
				do: [ :error | (WasmExit new status: 1) signal ] ]
]
