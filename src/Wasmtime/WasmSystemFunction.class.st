"
I am a function of WASI that Wasmtime does, and that can take long: it asks the system for something, or its work grows with what the program was given. A program calls me instead of Wasmtime. I call Wasmtime, and Pharo comes back in between. So the other processes get their turn, and the time limit is checked, after each of my calls. Otherwise all this counts as one instruction, and a program that reads a folder again and again would keep the image for seconds.

A function of WASI works on the memory that its caller exports. Pharo exports none. So I call it through a small module, which gets the memory of the program and exports it again: see #moduleText.

The other functions of WASI answer at once, whatever the program was given: clock_res_get, clock_time_get, fd_tell, sched_yield and proc_raise. They stay in Wasmtime. Three more are blocks of WasmProgramRun.

Example:

	(WasmSystemFunction parameters at: 'fd_read') ""#(#i32 #i32 #i32 #i32)""

Instance variables:
- name: the name of the function in WASI
- run: the WasmProgramRun of the program, which has the small module
"
Class {
	#name : 'WasmSystemFunction',
	#superclass : 'WasmMemoryHostFunction',
	#instVars : [
		'name',
		'run'
	],
	#category : 'Wasmtime-Programs',
	#package : 'Wasmtime',
	#tag : 'Programs'
}

{ #category : 'accessing' }
WasmSystemFunction class >> moduleText [
	"The module that calls Wasmtime with the memory of a program.
	The function now needs 8 bytes for the answer. It takes the first ones, and puts back what was there."

	| functions |
	functions := self parameters associations sorted: #key ascending.
	^ String streamContents: [ :stream |
			  stream << '(module
	(import "wasi_snapshot_preview1" "clock_time_get" (func $clock (param i32 i64 i32) (result i32)))'.
			  functions do: [ :each | self writeImport: each key parameters: each value on: stream ].
			  stream << '
	(import "program" "memory" (memory 0))
	(export "memory" (memory 0))
	(func (export "now") (param i32) (result i64) (local $kept i64)
		(local.set $kept (i64.load (i32.const 0)))
		(drop (call $clock (local.get 0) (i64.const 1) (i32.const 0)))
		(i64.load (i32.const 0))
		(i64.store (i32.const 0) (local.get $kept)))'.
			  functions do: [ :each | self writeFunction: each key parameters: each value on: stream ].
			  stream << ')' ]
]

{ #category : 'instance creation' }
WasmSystemFunction class >> named: aName for: aProgramRun [

	^ self new
		  name: aName for: aProgramRun;
		  yourself
]

{ #category : 'accessing' }
WasmSystemFunction class >> parameters [
	"The types of the parameters by the name of the function. Each function answers the number of an error, an i32."

	^ {
		  ('args_get' -> #( i32 i32 )).
		  ('args_sizes_get' -> #( i32 i32 )).
		  ('args_sizes_get' -> #( i32 i32 )).
		  ('environ_get' -> #( i32 i32 )).
		  ('environ_sizes_get' -> #( i32 i32 )).
		  ('environ_sizes_get' -> #( i32 i32 )).
		  ('fd_advise' -> #( i32 i64 i64 i32 )).
		  ('fd_allocate' -> #( i32 i64 i64 )).
		  ('fd_close' -> #( i32 )).
		  ('fd_datasync' -> #( i32 )).
		  ('fd_fdstat_get' -> #( i32 i32 )).
		  ('fd_fdstat_set_flags' -> #( i32 i32 )).
		  ('fd_fdstat_set_rights' -> #( i32 i64 i64 )).
		  ('fd_filestat_get' -> #( i32 i32 )).
		  ('fd_filestat_set_size' -> #( i32 i64 )).
		  ('fd_filestat_set_times' -> #( i32 i64 i64 i32 )).
		  ('fd_pread' -> #( i32 i32 i32 i64 i32 )).
		  ('fd_prestat_dir_name' -> #( i32 i32 i32 )).
		  ('fd_prestat_get' -> #( i32 i32 )).
		  ('fd_pwrite' -> #( i32 i32 i32 i64 i32 )).
		  ('fd_read' -> #( i32 i32 i32 i32 )).
		  ('fd_readdir' -> #( i32 i32 i32 i64 i32 )).
		  ('fd_renumber' -> #( i32 i32 )).
		  ('fd_seek' -> #( i32 i64 i32 i32 )).
		  ('fd_sync' -> #( i32 )).
		  ('fd_write' -> #( i32 i32 i32 i32 )).
		  ('path_create_directory' -> #( i32 i32 i32 )).
		  ('path_filestat_get' -> #( i32 i32 i32 i32 i32 )).
		  ('path_filestat_set_times' -> #( i32 i32 i32 i32 i64 i64 i32 )).
		  ('path_link' -> #( i32 i32 i32 i32 i32 i32 i32 )).
		  ('path_open' -> #( i32 i32 i32 i32 i32 i64 i64 i32 i32 )).
		  ('path_readlink' -> #( i32 i32 i32 i32 i32 i32 )).
		  ('path_remove_directory' -> #( i32 i32 i32 )).
		  ('path_rename' -> #( i32 i32 i32 i32 i32 i32 )).
		  ('path_symlink' -> #( i32 i32 i32 i32 i32 )).
		  ('path_unlink_file' -> #( i32 i32 i32 )).
		  ('random_get' -> #( i32 i32 )).
		  ('sock_accept' -> #( i32 i32 i32 )).
		  ('sock_recv' -> #( i32 i32 i32 i32 i32 i32 )).
		  ('sock_send' -> #( i32 i32 i32 i32 i32 )).
		  ('sock_shutdown' -> #( i32 i32 )) } asDictionary
]

{ #category : 'accessing' }
WasmSystemFunction class >> typeOf: aName [
	"The type of a function in #parameters."

	^ WasmFunctionType from: (self parameters at: aName) to: #( i32 )
]

{ #category : 'private' }
WasmSystemFunction class >> writeFunction: aName parameters: someTypes on: aStream [

	aStream << ('
	(func (export "{1}") (param {2}) (result i32) (call ${1}' format: {
			 aName.
			 (' ' join: someTypes) }).
	someTypes withIndexDo: [ :type :index | aStream << (' (local.get {1})' format: { (index - 1) }) ].
	aStream << '))'
]

{ #category : 'private' }
WasmSystemFunction class >> writeImport: aName parameters: someTypes on: aStream [

	aStream << ('
	(import "wasi_snapshot_preview1" "{1}" (func ${1} (param {2}) (result i32)))' format: {
			 aName.
			 (' ' join: someTypes) })
]

{ #category : 'converting' }
WasmSystemFunction >> as: anImport [
	"Answer me: I have my type already. A program that asks for another one is refused."

	self checkTypeOf: anImport
]

{ #category : 'initialization' }
WasmSystemFunction >> name: aName for: aProgramRun [

	name := aName.
	run := aProgramRun.
	type := self class typeOf: aName
]

{ #category : 'evaluating' }
WasmSystemFunction >> valueWithArguments: aCollection [

	^ run call: name with: aCollection allButFirst in: aCollection first
]
