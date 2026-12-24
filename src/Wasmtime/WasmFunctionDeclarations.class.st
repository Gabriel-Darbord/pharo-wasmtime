"
I declare the functions of the C API of Wasmtime that this binding calls: what each one answers, and what it takes. A program in C++ made by WasmHeaderCheck, in the package Wasmtime-Development, compares my declarations with the headers of Wasmtime.

Example:

	WasmFunctionDeclarations at: #wasmtime_module_delete ""#(void (pointer))""

The types are the messages of TFBasicType, and three more names: size for size_t, bool, and error for an address of wasmtime_error_t, which is nil when all went well.
"
Class {
	#name : 'WasmFunctionDeclarations',
	#superclass : 'Object',
	#category : 'Wasmtime-Library',
	#package : 'Wasmtime',
	#tag : 'Library'
}

{ #category : 'accessing' }
WasmFunctionDeclarations class >> all [
	"The declarations by the name of the function."

	| declarations |
	declarations := Dictionary new.
	{
		self configurationFunctions.
		self moduleFunctions.
		self typeFunctions.
		self storeFunctions.
		self callFunctions.
		self failureFunctions.
		self externFunctions.
		self referenceFunctions.
		self wasiFunctions.
		self componentFunctions.
		self componentCallFunctions.
		self componentTypeFunctions.
		self componentValueFunctions } do: [ :each |
		each do: [ :declaration | declarations at: declaration first put: declaration allButFirst ] ].
	^ declarations
]

{ #category : 'accessing' }
WasmFunctionDeclarations class >> at: aName [
	"The type that the function answers, and the list of the types that it takes."

	^ self all at: aName ifAbsent: [ WasmError signal: ('The function {1} of C is not declared.' format: { aName }) ]
]

{ #category : 'private' }
WasmFunctionDeclarations class >> callFunctions [

	^ #( #( wasmtime_func_call_async pointer #( pointer pointer pointer size pointer size pointer pointer ) )
	     #( wasmtime_linker_instantiate_async pointer #( pointer pointer pointer pointer pointer pointer ) )
	     #( wasmtime_call_future_poll bool #( pointer ) ) #( wasmtime_call_future_delete void #( pointer ) )
	     #( wasmtime_linker_new pointer #( pointer ) ) #( wasmtime_linker_delete void #( pointer ) )
	     #( wasmtime_linker_allow_shadowing void #( pointer bool ) ) #( wasmtime_linker_define error #( pointer pointer pointer
	           size pointer size pointer ) ) #( wasmtime_linker_define_async_func error #( pointer pointer size pointer size pointer
	           pointer uint64 pointer ) )
	     #( wasmtime_linker_define_wasi error #( pointer ) ) #( wasmtime_linker_get bool #( pointer pointer pointer size pointer
	           size pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> componentCallFunctions [

	^ #( #( wasmtime_component_func_call_async pointer #( pointer pointer pointer size pointer size pointer ) )
	     #( wasmtime_component_linker_new pointer #( pointer ) ) #( wasmtime_component_linker_delete void #( pointer ) )
	     #( wasmtime_component_linker_allow_shadowing void #( pointer bool ) )
	     #( wasmtime_component_linker_root pointer #( pointer ) ) #( wasmtime_component_linker_instance_add_instance
	        error #( pointer pointer size pointer ) )
	     #( wasmtime_component_linker_instance_add_module error #( pointer pointer size pointer ) )
	     #( wasmtime_component_linker_instance_add_func_async error #( pointer pointer size pointer uint64 pointer ) )
	     #( wasmtime_component_linker_instance_add_resource error #( pointer pointer size pointer pointer uint64 pointer ) )
	     #( wasmtime_component_linker_instance_delete void #( pointer ) )
	     #( wasmtime_component_linker_instantiate_async pointer #( pointer pointer pointer pointer pointer ) )
	     #( wasmtime_component_linker_add_wasip2_async error #( pointer ) )
	     #( wasmtime_component_instance_get_export_index pointer #( pointer pointer pointer pointer size ) )
	     #( wasmtime_component_instance_get_func bool #( pointer pointer pointer pointer ) )
	     #( wasmtime_component_export_index_delete void #( pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> componentFunctions [

	^ #( #( wasmtime_component_new error #( pointer pointer size pointer ) )
	     #( wasmtime_component_serialize error #( pointer pointer ) ) #( wasmtime_component_deserialize
	        error #( pointer pointer size pointer ) ) #( wasmtime_component_delete void #( pointer ) )
	     #( wasmtime_component_type pointer #( pointer ) ) #( wasmtime_component_type_delete void #( pointer ) )
	     #( wasmtime_component_type_import_count size #( pointer pointer ) )
	     #( wasmtime_component_type_import_nth bool #( pointer pointer size pointer pointer pointer ) )
	     #( wasmtime_component_type_export_count size #( pointer pointer ) )
	     #( wasmtime_component_type_export_nth bool #( pointer pointer size pointer pointer pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> componentTypeFunctions [

	^ #( #( wasmtime_component_extern_type void #( pointer pointer ) ) #( wasmtime_component_extern_delete
	        void #( pointer ) ) #( wasmtime_component_item_delete void #( pointer ) )
	     #( wasmtime_component_instance_type_export_count size #( pointer pointer ) )
	     #( wasmtime_component_instance_type_export_nth bool #( pointer pointer size pointer pointer pointer ) )
	     #( wasmtime_component_func_type_param_count size #( pointer ) )
	     #( wasmtime_component_func_type_param_nth bool #( pointer size pointer pointer pointer ) )
	     #( wasmtime_component_func_type_result bool #( pointer pointer ) )
	     #( wasmtime_component_list_type_element void #( pointer pointer ) )
	     #( wasmtime_component_record_type_field_count size #( pointer ) )
	     #( wasmtime_component_record_type_field_nth bool #( pointer size pointer pointer pointer ) )
	     #( wasmtime_component_tuple_type_types_count size #( pointer ) )
	     #( wasmtime_component_tuple_type_types_nth bool #( pointer size pointer ) )
	     #( wasmtime_component_variant_type_case_count size #( pointer ) )
	     #( wasmtime_component_variant_type_case_nth bool #( pointer size pointer pointer pointer pointer ) )
	     #( wasmtime_component_enum_type_names_count size #( pointer ) )
	     #( wasmtime_component_enum_type_names_nth bool #( pointer size pointer pointer ) )
	     #( wasmtime_component_flags_type_names_count size #( pointer ) )
	     #( wasmtime_component_flags_type_names_nth bool #( pointer size pointer pointer ) )
	     #( wasmtime_component_option_type_ty void #( pointer pointer ) )
	     #( wasmtime_component_result_type_ok bool #( pointer pointer ) )
	     #( wasmtime_component_result_type_err bool #( pointer pointer ) )
	     #( wasmtime_component_map_type_key void #( pointer pointer ) )
	     #( wasmtime_component_map_type_value void #( pointer pointer ) )
	     #( wasmtime_component_valtype_delete void #( pointer ) ) #( wasmtime_component_resource_type_clone
	        pointer #( pointer ) ) #( wasmtime_component_resource_type_equal bool #( pointer pointer ) )
	     #( wasmtime_component_resource_type_delete void #( pointer ) )
	     #( wasmtime_component_resource_type_new_host pointer #( uint32 ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> componentValueFunctions [

	^ #( #( wasmtime_component_val_new pointer #( pointer ) ) #( wasmtime_component_val_delete void #( pointer ) )
	     #( wasmtime_component_vallist_new_uninit void #( pointer size ) )
	     #( wasmtime_component_valrecord_new_uninit void #( pointer size ) )
	     #( wasmtime_component_valtuple_new_uninit void #( pointer size ) )
	     #( wasmtime_component_valflags_new_uninit void #( pointer size ) )
	     #( wasmtime_component_valmap_new_uninit void #( pointer size ) )
	     #( wasmtime_component_resource_any_clone pointer #( pointer ) )
	     #( wasmtime_component_resource_any_delete void #( pointer ) ) #( wasmtime_component_resource_any_to_host
	        error #( pointer pointer pointer ) ) #( wasmtime_component_resource_host_to_any error #( pointer pointer pointer ) )
	     #( wasmtime_component_resource_host_new pointer #( bool uint32 uint32 ) )
	     #( wasmtime_component_resource_host_rep uint32 #( pointer ) ) #( wasmtime_component_resource_host_type
	        uint32 #( pointer ) ) #( wasmtime_component_resource_host_delete void #( pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> configurationFunctions [

	^ #( #( wasm_config_new pointer #(  ) ) #( wasm_config_delete void #( pointer ) ) #( wasm_engine_new_with_config
	        pointer #( pointer ) ) #( wasm_engine_delete void #( pointer ) ) #( wasmtime_config_signals_based_traps_set
	        void #( pointer bool ) ) #( wasmtime_config_concurrency_support_set void #( pointer bool ) )
	     #( wasmtime_config_consume_fuel_set void #( pointer bool ) ) #( wasmtime_config_max_wasm_stack_set
	        void #( pointer size ) ) #( wasmtime_config_async_stack_size_set void #( pointer size ) )
	     #( wasmtime_config_parallel_compilation_set void #( pointer bool ) )
	     #( wasmtime_config_cranelift_opt_level_set void #( pointer uint8 ) )
	     #( wasmtime_config_wasm_tail_call_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_reference_types_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_function_references_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_gc_set void #( pointer bool ) ) #( wasmtime_config_wasm_simd_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_relaxed_simd_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_relaxed_simd_deterministic_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_bulk_memory_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_multi_value_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_multi_memory_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_memory64_set void #( pointer bool ) ) #( wasmtime_config_wasm_wide_arithmetic_set
	        void #( pointer bool ) ) #( wasmtime_config_wasm_exceptions_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_custom_page_sizes_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_threads_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_component_model_accessors_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_component_model_canonical_names_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_component_model_implements_set void #( pointer bool ) )
	     #( wasmtime_config_wasm_component_model_map_set void #( pointer bool ) ) )
]

{ #category : 'converting' }
WasmFunctionDeclarations class >> definitionOf: aName [

	| declaration |
	declaration := self at: aName.
	^ TFFunctionDefinition
		  parameterTypes: (declaration second collect: [ :each | self typeNamed: each ])
		  returnType: (self typeNamed: declaration first)
]

{ #category : 'private' }
WasmFunctionDeclarations class >> externFunctions [

	^ #( #( wasmtime_instance_export_get bool #( pointer pointer pointer size pointer ) )
	     #( wasmtime_instance_export_nth bool #( pointer pointer size pointer pointer pointer ) )
	     #( wasmtime_extern_type pointer #( pointer pointer ) ) #( wasmtime_func_type pointer #( pointer pointer ) )
	     #( wasmtime_memory_new error #( pointer pointer pointer ) ) #( wasmtime_memory_data pointer #( pointer pointer ) )
	     #( wasmtime_memory_data_size size #( pointer pointer ) ) #( wasmtime_memory_size uint64 #( pointer pointer ) )
	     #( wasmtime_memory_grow error #( pointer pointer uint64 pointer ) )
	     #( wasmtime_table_new error #( pointer pointer pointer pointer ) )
	     #( wasmtime_table_get bool #( pointer pointer uint64 pointer ) )
	     #( wasmtime_table_set error #( pointer pointer uint64 pointer ) )
	     #( wasmtime_table_size uint64 #( pointer pointer ) ) #( wasmtime_table_grow error #( pointer pointer uint64 pointer pointer ) )
	     #( wasmtime_global_new error #( pointer pointer pointer pointer ) )
	     #( wasmtime_global_get void #( pointer pointer pointer ) ) #( wasmtime_global_set error #( pointer pointer pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> failureFunctions [

	^ #( #( wasmtime_error_message void #( pointer pointer ) ) #( wasmtime_error_delete void #( pointer ) )
	     #( wasmtime_error_exit_status bool #( pointer pointer ) ) #( wasmtime_error_wasm_trace void #( pointer pointer ) ) #( wasm_trap_message void #( pointer pointer ) )
	     #( wasm_trap_delete void #( pointer ) ) #( wasm_trap_trace void #( pointer pointer ) )
	     #( wasmtime_trap_code bool #( pointer pointer ) ) #( wasm_frame_vec_delete void #( pointer ) )
	     #( wasm_frame_func_index uint32 #( pointer ) ) #( wasm_frame_func_offset size #( pointer ) )
	     #( wasm_frame_module_offset size #( pointer ) ) #( wasmtime_frame_func_name pointer #( pointer ) )
	     #( wasmtime_frame_module_name pointer #( pointer ) ) #( wasmtime_context_has_exception bool #( pointer ) )
	     #( wasmtime_context_take_exception bool #( pointer pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> moduleFunctions [

	^ #( #( wasmtime_wat2wasm error #( pointer size pointer ) ) #( wasmtime_module_new error #( pointer pointer size pointer ) )
	     #( wasmtime_module_validate error #( pointer pointer size ) ) #( wasmtime_module_delete void #( pointer ) )
	     #( wasmtime_module_imports void #( pointer pointer ) ) #( wasmtime_module_exports void #( pointer pointer ) )
	     #( wasmtime_module_serialize error #( pointer pointer ) ) #( wasmtime_module_deserialize error #( pointer pointer size pointer ) )
	     #( wasm_byte_vec_delete void #( pointer ) ) #( wasm_byte_vec_new void #( pointer size pointer ) )
	     #( wasm_importtype_vec_delete void #( pointer ) ) #( wasm_exporttype_vec_delete void #( pointer ) )
	     #( wasm_importtype_module pointer #( pointer ) ) #( wasm_importtype_name pointer #( pointer ) )
	     #( wasm_importtype_type pointer #( pointer ) ) #( wasm_exporttype_name pointer #( pointer ) )
	     #( wasm_exporttype_type pointer #( pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> referenceFunctions [

	^ #( #( wasmtime_externref_new bool #( pointer uint64 pointer pointer ) )
	     #( wasmtime_externref_data uint64 #( pointer pointer ) ) #( wasmtime_val_unroot void #( pointer ) )
	     #( wasmtime_val_clone void #( pointer pointer ) ) #( wasmtime_anyref_from_i31 void #( pointer uint32 pointer ) )
	     #( wasmtime_anyref_is_i31 bool #( pointer pointer ) ) #( wasmtime_anyref_i31_get_s bool #( pointer pointer pointer ) )
	     #( wasmtime_anyref_is_eqref bool #( pointer pointer ) ) #( wasmtime_anyref_is_struct bool #( pointer pointer ) )
	     #( wasmtime_anyref_is_array bool #( pointer pointer ) ) #( wasmtime_exnref_tag error #( pointer pointer pointer ) )
	     #( wasmtime_exnref_field_count size #( pointer pointer ) ) #( wasmtime_exnref_field error #( pointer pointer size pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> storeFunctions [

	^ #( #( wasmtime_store_new pointer #( pointer pointer pointer ) ) #( wasmtime_store_delete void #( pointer ) )
	     #( wasmtime_store_context pointer #( pointer ) ) #( wasmtime_store_limiter void #( pointer int64 int64 int64 int64 int64 ) )
	     #( wasmtime_context_set_fuel error #( pointer uint64 ) ) #( wasmtime_context_get_fuel error #( pointer pointer ) )
	     #( wasmtime_context_fuel_async_yield_interval error #( pointer uint64 ) )
	     #( wasmtime_context_gc error #( pointer ) ) )
]

{ #category : 'private' }
WasmFunctionDeclarations class >> typeFunctions [

	^ #( #( wasm_externtype_kind uint8 #( pointer ) ) #( wasm_externtype_delete void #( pointer ) )
	     #( wasm_externtype_as_functype_const pointer #( pointer ) ) #( wasm_externtype_as_globaltype_const
	        pointer #( pointer ) ) #( wasm_externtype_as_tabletype_const pointer #( pointer ) )
	     #( wasm_externtype_as_memorytype_const pointer #( pointer ) ) #( wasm_externtype_as_tagtype_const
	        pointer #( pointer ) ) #( wasm_valtype_new pointer #( uint8 ) ) #( wasm_valtype_delete void #( pointer ) )
	     #( wasmtime_valtype_new void #( pointer pointer ) ) #( wasmtime_valtype_delete void #( pointer ) )
	     #( wasmtime_valtype_to_wasm pointer #( pointer pointer ) ) #( wasm_valtype_vec_new void #( pointer size pointer ) )
	     #( wasm_functype_new pointer #( pointer pointer ) ) #( wasm_functype_delete void #( pointer ) )
	     #( wasm_functype_params pointer #( pointer ) ) #( wasm_functype_results pointer #( pointer ) )
	     #( wasm_globaltype_new pointer #( pointer uint8 ) ) #( wasm_globaltype_delete void #( pointer ) )
	     #( wasm_globaltype_content pointer #( pointer ) ) #( wasm_globaltype_mutability uint8 #( pointer ) )
	     #( wasm_tabletype_new pointer #( pointer pointer ) ) #( wasm_tabletype_delete void #( pointer ) )
	     #( wasm_tabletype_element pointer #( pointer ) ) #( wasmtime_tabletype_minimum uint64 #( pointer ) )
	     #( wasmtime_tabletype_maximum bool #( pointer pointer ) ) #( wasmtime_tabletype_is64 bool #( pointer ) )
	     #( wasmtime_memorytype_new error #( uint64 bool uint64 bool bool uint8 pointer ) )
	     #( wasm_memorytype_delete void #( pointer ) ) #( wasmtime_memorytype_minimum uint64 #( pointer ) )
	     #( wasmtime_memorytype_maximum bool #( pointer pointer ) ) #( wasmtime_memorytype_is64 bool #( pointer ) )
	     #( wasmtime_memorytype_isshared bool #( pointer ) ) #( wasmtime_memorytype_page_size uint64 #( pointer ) )
	     #( wasm_tagtype_functype pointer #( pointer ) ) #( wasm_tagtype_delete void #( pointer ) ) )
]

{ #category : 'converting' }
WasmFunctionDeclarations class >> typeNamed: aName [
	"The type for a call. In C a bool is one byte, and size_t has the size of an address."

	aName = #bool ifTrue: [ ^ TFBasicType uint8 ].
	aName = #size ifTrue: [ ^ TFBasicType uint64 ].
	aName = #int64 ifTrue: [ ^ TFBasicType sint64 ].
	aName = #error ifTrue: [ ^ TFBasicType pointer ].
	^ TFBasicType perform: aName
]

{ #category : 'private' }
WasmFunctionDeclarations class >> wasiFunctions [

	^ #( #( wasi_config_new pointer #(  ) ) #( wasi_config_delete void #( pointer ) ) #( wasi_config_set_argv bool #( pointer size
	           pointer ) ) #( wasi_config_set_env bool #( pointer size pointer pointer ) )
	     #( wasi_config_set_stdin_bytes void #( pointer pointer ) ) #( wasi_config_preopen_dir bool #( pointer pointer pointer
	           bool ) ) #( wasi_config_set_stdout_file bool #( pointer pointer ) ) #( wasi_config_set_stderr_file bool #( pointer pointer ) ) #( wasmtime_context_set_wasi error #( pointer pointer ) )
	     #( wasmtime_caller_export_get bool #( pointer pointer size pointer ) ) )
]
