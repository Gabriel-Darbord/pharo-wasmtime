"
I compare what this binding believes about the C API of Wasmtime with its headers: the sizes and the places in WasmLayout, the numbers of kinds and traps, and what each function in WasmFunctionDeclarations takes and answers. For this I write a small program in C++, compile it with the headers, and read what it prints. The archives of Wasmtime hold the headers.

Example, for a machine that has the command c++:

	(WasmHeaderCheck on: WasmLibrary find file parent parent / 'include') differences ""an empty collection""

Instance variables:
- headers: the folder with wasmtime.h
"
Class {
	#name : 'WasmHeaderCheck',
	#superclass : 'Object',
	#instVars : [
		'headers'
	],
	#pools : [
		'WasmLayout'
	],
	#category : 'Wasmtime-Development-Checks',
	#package : 'Wasmtime-Development',
	#tag : 'Checks'
}

{ #category : 'instance creation' }
WasmHeaderCheck class >> on: aFolder [

	^ self new
		  headers: aFolder;
		  yourself
]

{ #category : 'facts' }
WasmHeaderCheck >> callbacks [
	"The functions of Pharo that C calls, by the name of their type in C. See WasmRuntime>>#createCallbacks."

	^ {
		  (#wasmtime_func_async_callback_t -> #( void #( pointer pointer pointer size pointer size pointer pointer ) )).
		  (#wasmtime_func_async_continuation_callback_t -> #( bool #( pointer ) )).
		  (#wasmtime_component_func_async_callback_t -> #( void #( pointer pointer pointer pointer size pointer size pointer pointer ) )).
		  (#wasmtime_component_resource_destructor_t -> #( error #( pointer pointer uint32 ) )) }
]

{ #category : 'facts' }
WasmHeaderCheck >> componentItemNumbers [

	^ #( COMPONENT COMPONENT_INSTANCE MODULE COMPONENT_FUNC RESOURCE CORE_FUNC TYPE ) withIndexCollect: [ :each :index |
		  'WASMTIME_COMPONENT_ITEM_' , each -> (index - 1) ]
]

{ #category : 'facts' }
WasmHeaderCheck >> componentLayouts [
	"The vectors of lists, records and the others all have the same form."

	| vectors |
	vectors := #( vallist valrecord valtuple valflags valmap ) flatCollect: [ :each |
			           {
				           (('sizeof(wasmtime_component_{1}_t)' format: { each }) -> VectorSize).
				           (('offsetof(wasmtime_component_{1}_t, size)' format: { each }) -> 0).
				           (('offsetof(wasmtime_component_{1}_t, data)' format: { each }) -> VectorData) } ].
	^ vectors , {
		  ('sizeof(wasmtime_component_val_t)' -> ComponentValueSize).
		  ('offsetof(wasmtime_component_val_t, kind)' -> 0).
		  ('offsetof(wasmtime_component_val_t, of)' -> ComponentValueContent).
		  ('sizeof(wasmtime_component_valtype_t)' -> ComponentTypeSize).
		  ('offsetof(wasmtime_component_valtype_t, kind)' -> 0).
		  ('offsetof(wasmtime_component_valtype_t, of)' -> ComponentTypeContent).
		  ('sizeof(wasmtime_component_item_t)' -> ComponentItemSize).
		  ('offsetof(wasmtime_component_item_t, kind)' -> 0).
		  ('offsetof(wasmtime_component_item_t, of)' -> ComponentItemContent).
		  ('sizeof(wasmtime_component_func_t)' -> ComponentFunctionSize).
		  ('sizeof(wasmtime_component_instance_t)' -> ComponentInstanceSize).
		  ('sizeof(wasmtime_component_valrecord_entry_t)' -> RecordEntrySize).
		  ('offsetof(wasmtime_component_valrecord_entry_t, name)' -> 0).
		  ('offsetof(wasmtime_component_valrecord_entry_t, val)' -> RecordEntryValue).
		  ('sizeof(wasmtime_component_valmap_entry_t)' -> MapEntrySize).
		  ('offsetof(wasmtime_component_valmap_entry_t, key)' -> 0).
		  ('offsetof(wasmtime_component_valmap_entry_t, value)' -> MapEntryValue).
		  ('offsetof(wasmtime_component_valvariant_t, discriminant)' -> 0).
		  ('offsetof(wasmtime_component_valvariant_t, val)' -> VariantPayload).
		  ('offsetof(wasmtime_component_valresult_t, is_ok)' -> 0).
		  ('offsetof(wasmtime_component_valresult_t, val)' -> ResultPayload) }
]

{ #category : 'facts' }
WasmHeaderCheck >> componentTypeNumbers [
	"In the order of WasmWitType class>>#kinds."

	^ #( BOOL S8 S16 S32 S64 U8 U16 U32 U64 F32 F64 CHAR STRING LIST RECORD TUPLE VARIANT ENUM OPTION RESULT FLAGS OWN BORROW FUTURE
	     STREAM ERROR_CONTEXT MAP ) withIndexCollect: [ :each :index | 'WASMTIME_COMPONENT_VALTYPE_' , each -> (index - 1) ]
]

{ #category : 'facts' }
WasmHeaderCheck >> componentValueNumbers [

	| simple |
	simple := WasmWitInteger all , WasmWitFloat all collect: [ :each | each printString asUppercase -> each ].
	^ simple , {
		  ('BOOL' -> WasmWitBoolean new).
		  ('CHAR' -> WasmWitCharacter new).
		  ('STRING' -> WasmWitString new).
		  ('LIST' -> WasmWitList new).
		  ('RECORD' -> WasmWitRecord new).
		  ('TUPLE' -> WasmWitTuple new).
		  ('VARIANT' -> WasmWitVariant new).
		  ('ENUM' -> WasmWitEnum new).
		  ('OPTION' -> WasmWitOption new).
		  ('RESULT' -> WasmWitResult new).
		  ('FLAGS' -> WasmWitFlags new).
		  ('RESOURCE' -> WasmWitHandle new).
		  ('MAP' -> WasmWitMap new) } collect: [ :each | 'WASMTIME_COMPONENT_' , each key -> each value valueKind ]
]

{ #category : 'facts' }
WasmHeaderCheck >> constantFor: aName [
	"MEMORY_OUT_OF_BOUNDS for memoryOutOfBounds."

	^ String streamContents: [ :stream |
			  aName do: [ :character |
					  character isUppercase ifTrue: [ stream << '_' ].
					  stream nextPut: character asUppercase ] ]
]

{ #category : 'facts' }
WasmHeaderCheck >> coreLayouts [

	^ {
		  ('sizeof(wasmtime_val_t)' -> ValueSize).
		  ('offsetof(wasmtime_val_t, of)' -> ValueContent).
		  ('offsetof(wasmtime_val_t, kind)' -> 0).
		  ('sizeof(wasmtime_v128)' -> 16).
		  ('sizeof(wasmtime_valtype_t)' -> ValueTypeSize).
		  ('offsetof(wasmtime_valtype_t, kind)' -> 0).
		  ('offsetof(wasmtime_valtype_t, reftype.nullable)' -> ValueTypeNullable).
		  ('offsetof(wasmtime_valtype_t, reftype.heaptype.kind)' -> ValueTypeHeapKind).
		  ('sizeof(wasmtime_extern_t)' -> ExternSize).
		  ('offsetof(wasmtime_extern_t, kind)' -> 0).
		  ('offsetof(wasmtime_extern_t, of)' -> ExternContent).
		  ('sizeof(wasm_byte_vec_t)' -> VectorSize).
		  ('offsetof(wasm_byte_vec_t, size)' -> 0).
		  ('offsetof(wasm_byte_vec_t, data)' -> VectorData).
		  ('sizeof(wasm_valtype_vec_t)' -> VectorSize).
		  ('offsetof(wasm_valtype_vec_t, data)' -> VectorData).
		  ('sizeof(wasm_frame_vec_t)' -> VectorSize).
		  ('sizeof(wasmtime_func_t)' -> FunctionSize).
		  ('sizeof(wasmtime_memory_t)' -> MemorySize).
		  ('sizeof(wasmtime_global_t)' -> GlobalSize).
		  ('sizeof(wasmtime_table_t)' -> TableSize).
		  ('sizeof(wasmtime_instance_t)' -> InstanceSize).
		  ('sizeof(wasmtime_anyref_t)' -> ReferenceSize).
		  ('sizeof(wasmtime_externref_t)' -> ReferenceSize).
		  ('sizeof(wasmtime_exnref_t)' -> ReferenceSize).
		  ('offsetof(wasmtime_async_continuation_t, callback)' -> 0).
		  ('offsetof(wasmtime_async_continuation_t, env)' -> ContinuationEnvironment).
		  ('offsetof(wasmtime_async_continuation_t, finalizer)' -> ContinuationFinalizer).
		  ('sizeof(wasm_limits_t)' -> LimitsSize).
		  ('offsetof(wasm_limits_t, min)' -> 0).
		  ('offsetof(wasm_limits_t, max)' -> LimitsMaximum).
		  ('wasm_limits_max_default' -> 16rFFFFFFFF) }
]

{ #category : 'running' }
WasmHeaderCheck >> difference: aName expected: aValue got: anotherValue [

	^ '{1}: {2} in Pharo, {3} in C' format: {
			  aName.
			  aValue.
			  anotherValue }
]

{ #category : 'running' }
WasmHeaderCheck >> differences [
	"A text for each thing that the headers say otherwise."

	| actual differences |
	actual := Dictionary new.
	self output linesDo: [ :line |
			| parts |
			parts := line splitOn: Character tab.
			actual at: parts first put: parts last ].
	differences := OrderedCollection new.
	self layouts , self numbers do: [ :each |
			(actual at: each key) = each value asString ifFalse: [
				differences add: (self difference: each key expected: each value got: (actual at: each key)) ] ].
	self signatures keysAndValuesDo: [ :name :types |
			(self types: types match: ((actual at: name) splitOn: Character space)) ifFalse: [
				differences add: (self difference: name expected: (' ' join: types) got: (actual at: name)) ] ].
	^ differences
]

{ #category : 'facts' }
WasmHeaderCheck >> externNumbers [

	^ WasmExtern subclasses asArray collect: [ :each |
			  'WASMTIME_EXTERN_' , (each == WasmFunction
				   ifTrue: [ 'FUNC' ]
				   ifFalse: [ (each name allButFirst: 4) asUppercase ]) -> each kind ]
]

{ #category : 'facts' }
WasmHeaderCheck >> externTypeNumbers [

	^ WasmExternType kinds withIndexCollect: [ :each :index |
			  'WASM_EXTERN_' , (each == WasmFunctionType
				   ifTrue: [ 'FUNC' ]
				   ifFalse: [ ((each name allButFirst: 4) allButLast: 4) asUppercase ]) -> (index - 1) ]
]

{ #category : 'accessing' }
WasmHeaderCheck >> headers: aFolder [

	headers := aFolder asFileReference
]

{ #category : 'facts' }
WasmHeaderCheck >> heapNumbers [

	^ WasmReferenceType heapKinds withIndexCollect: [ :each :index |
		  'WASMTIME_HEAPTYPE_KIND_' , (self constantFor: each) -> (index - 1) ]
]

{ #category : 'facts' }
WasmHeaderCheck >> layouts [
	"What the binding uses, by the expression of C that must give it."

	^ self coreLayouts , self componentLayouts
]

{ #category : 'facts' }
WasmHeaderCheck >> numbers [
	"The numbers of kinds, by their name in C."

	^ {
		  self valueNumbers.
		  self externNumbers.
		  self externTypeNumbers.
		  self heapNumbers.
		  self trapNumbers.
		  self componentItemNumbers.
		  self componentTypeNumbers.
		  self componentValueNumbers } flattened
]

{ #category : 'program' }
WasmHeaderCheck >> output [
	"What the program prints. The compiler checks each function and each field: a wrong name is an error here."

	| folder command |
	folder := (FileLocator temp / ('wasm-headers-' , UUID new asString)) asFileReference ensureCreateDirectory.
	^ [
		  folder / 'check.cpp' writeStreamDo: [ :stream | stream << (self programText withLineEndings: String lf) ].
		  command := 'cd ''{1}'' && c++ -std=c++17 -I ''{2}'' -o check check.cpp > output 2>&1 && ./check > output' format: {
				             folder fullName.
				             headers fullName }.
		  (LibC runCommand: command) isZero ifFalse: [
			  WasmError signal: 'The program for the headers failed: ' , (folder / 'output') contents ].
		  (folder / 'output') contents ] ensure: [ folder deleteAll ]
]

{ #category : 'program' }
WasmHeaderCheck >> programStart [
	"The program only looks at the types of the functions, so that it needs the headers but no library."

	^ '#include <cstddef>
#include <cstdio>
#include <type_traits>
#include <wasm.h>
#include <wasi.h>
#include <wasmtime.h>

template <typename T> const char *name() {
  if constexpr (std::is_void_v<T>) return "void";
  else if constexpr (std::is_same_v<T, bool>) return "bool";
  else if constexpr (std::is_same_v<T, wasmtime_error_t *>) return "error";
  else if constexpr (std::is_same_v<T, void *> || std::is_same_v<T, const void *>) return "anything";
  else if constexpr (std::is_pointer_v<T>) return "pointer";
  else if constexpr (std::is_enum_v<T>) return name<std::underlying_type_t<T>>();
  else if constexpr (std::is_integral_v<T> && std::is_signed_v<T>)
    return sizeof(T) == 8 ? "int64" : sizeof(T) == 4 ? "int32" : sizeof(T) == 2 ? "int16" : "int8";
  else if constexpr (std::is_integral_v<T>)
    return sizeof(T) == 8 ? "uint64" : sizeof(T) == 4 ? "uint32" : sizeof(T) == 2 ? "uint16" : "uint8";
  else return "structure";
}

template <typename F> struct Signature;
template <typename R, typename... A> struct Signature<R(A...)> {
  static void print(const char *function) {
    std::printf("%s\t%s", function, name<R>());
    (std::printf(" %s", name<A>()), ...);
    std::printf("\n");
  }
};

void number(const char *expression, unsigned long long value) { std::printf("%s\t%llu\n", expression, value); }

int main() {
'
]

{ #category : 'program' }
WasmHeaderCheck >> programText [

	^ String streamContents: [ :stream |
			  stream << self programStart.
			  self layouts , self numbers do: [ :each |
					  stream
						  << ('  number("{1}", {1});' format: { each key });
						  lf ].
			  WasmFunctionDeclarations all keys sorted do: [ :each |
					  stream
						  << ('  Signature<decltype({1})>::print("{1}");' format: { each });
						  lf ].
			  self callbacks do: [ :each |
					  stream
						  << ('  Signature<std::remove_pointer_t<{1}>>::print("{1}");' format: { each key });
						  lf ].
			  stream
				  << '}';
				  lf ]
]

{ #category : 'facts' }
WasmHeaderCheck >> signatureOf: aDeclaration [

	^ { aDeclaration first } , aDeclaration second collect: [ :each |
			  each = #size
				  ifTrue: [ #uint64 ]
				  ifFalse: [ each ] ]
]

{ #category : 'facts' }
WasmHeaderCheck >> signatures [

	| signatures |
	signatures := WasmFunctionDeclarations all collect: [ :each | self signatureOf: each ].
	self callbacks do: [ :each | signatures at: each key put: (self signatureOf: each value) ].
	^ signatures
]

{ #category : 'facts' }
WasmHeaderCheck >> trapNumbers [

	| numbers |
	numbers := WasmTrap codes withIndexCollect: [ :each :index |
			           'WASMTIME_TRAP_CODE_' , (each first = #unreachable
				            ifTrue: [ 'UNREACHABLE_CODE_REACHED' ]
				            ifFalse: [ self constantFor: each first ]) -> (index - 1) ].
	^ numbers
	  ,
	  (WasmTrap componentCodes associations collect: [ :each |
		   'WASMTIME_TRAP_CODE_' , (self constantFor: each value first) -> each key ])
]

{ #category : 'running' }
WasmHeaderCheck >> types: types match: actualTypes [
	"The first type is that of the answer. A 'void *' can carry an address or a number of Pharo. An error is only special as an answer."

	^ types size = actualTypes size and: [
			  (1 to: types size) allSatisfy: [ :index |
					  | actual |
					  actual := actualTypes at: index.
					  (index > 1 and: [ actual = 'error' ]) ifTrue: [ actual := 'pointer' ].
					  actual = (types at: index) or: [ actual = 'anything' and: [ #( pointer uint64 ) includes: (types at: index) ] ] ] ]
]

{ #category : 'facts' }
WasmHeaderCheck >> valueNumbers [

	^ #( i32 i64 f32 f64 v128 funcref externref anyref exnref ) collect: [ :name |
			  | type |
			  type := WasmValueType named: name.
			  'WASMTIME_' , name asUppercase -> (type isReference
				   ifTrue: [ type valueKind ]
				   ifFalse: [ type kind ]) ]
]
