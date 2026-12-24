# Calling a module

An instance answers what its module exports, by name:

```smalltalk
| instance divide |
instance := (WasmModule fromText: '(module
	(func (export "divide") (param i32 i32) (result i32 i32)
		(i32.div_s (local.get 0) (local.get 1))
		(i32.rem_s (local.get 0) (local.get 1))))') instantiate.
divide := instance at: 'divide'.
divide value: 17 value: 5 "#(3 2)"
```

A function is called like a block: `value`, `value:value:` or
`valueWithArguments:`. It answers `nil` when it has no result, the value for one
result, and an array for several.

## Values

| Type | Takes | Answers |
| --- | --- | --- |
| `i32`, `i64` | an integer, with or without a sign | an integer with a sign |
| `f32`, `f64` | any number | a `Float` |
| `v128` | a `ByteArray` of 16 bytes | the same |
| `funcref` | a `WasmFunction` of the same store, or `nil` | the same |
| `externref` | any object of Pharo | the same object |
| `anyref` and its kinds | an integer of 31 bits with a sign, a `WasmReference`, or `nil` | the same |
| `exnref` | a `WasmReference` | the same |

- A module does not say whether an integer has a sign. So `i32` takes -1 and
  4294967295, which are the same bits, and answers -1.
- An object that does not fit signals a `WasmArgumentError`, and the module does
  not run.
- An `f32` can hold NaN values of two kinds, quiet and signalling. A `Float` of
  Pharo holds only the quiet ones. A signalling one becomes quiet when it goes
  through Pharo.
- A module cannot look into an `externref`. It can keep it and give it back. Pharo
  keeps the object as long as the module holds it.
- A `WasmReference` is a structure or an array that the module made with its own
  garbage collector. See the class comment.

## Memory

Modules exchange texts and structures through their memory. An address is a number
that begins with 0:

```smalltalk
| memory |
memory := (WasmModule fromText: '(module (memory (export "memory") 1))') instantiate at: 'memory'.
memory stringAt: 100 put: 'Hello'.
memory uint32AtOffset: 200 put: 7.
{ memory stringAt: 100 size: 5. memory bytesAt: 200 size: 4 } "#('Hello' #[7 0 0 0])"
```

- Texts are in UTF-8. `stringAt:put:` answers the number of bytes.
- Numbers are little-endian, as WebAssembly has them.
- Each access is checked. Outside of the memory, it signals a
  `SubscriptOutOfBounds`.
- `growBy:` adds pages of 64 KiB.

To call a function that takes a text, a module usually exports a function that
reserves memory. Its name depends on the compiler and the library, `malloc` for
instance.

## Tables and globals

```smalltalk
| instance table counter |
instance := (WasmModule fromText: '(module
	(table (export "things") 4 externref)
	(global (export "counter") (mut i32) (i32.const 5)))') instantiate.
table := instance at: 'things'.
table at: 0 put: Object.
counter := instance at: 'counter'.
counter value: counter value + 1.
{ table at: 0. table size. counter value } "{Object. 4. 6}"
```

The indexes of a table begin with 0, as the module counts them. A global that the
module declared as a constant cannot be changed.

A memory, a table or a global can also be made in Pharo, and given to several
modules of one store:

```smalltalk
| store memory |
store := WasmStore new.
memory := WasmMemory in: store type: (WasmMemoryType from: 1 to: 10).
(WasmModule fromText: '(module (import "env" "memory" (memory 1)))')
	instantiateIn: store
	with: [ :imports | imports at: 'env' at: 'memory' put: memory ].
```

## Traps

When a module does what WebAssembly does not allow, it is stopped, and a `WasmTrap`
is signalled:

```smalltalk
| instance |
instance := (WasmModule fromText: '(module
	(func $divide (param i32 i32) (result i32) (i32.div_s (local.get 0) (local.get 1)))
	(func (export "half") (param i32) (result i32) (call $divide (local.get 0) (i32.const 0))))') instantiate.
[ (instance at: 'half') value: 10 ]
	on: WasmTrap
	do: [ :trap | { trap code. trap frames collect: [ :each | each functionName ] } ]
	"#(#integerDivisionByZero #('divide' nil))"
```

- `code` is a symbol, see `WasmTrap class >> codes`.
- `frames` is the stack of the module, the innermost function first. The names are
  there when the module has them.
- The instance can be called again. What the module changed before the trap stays
  changed.

A module can also throw an exception of WebAssembly. When it does not catch it, a
`WasmUncaughtException` is signalled, with the values of the exception.

## Processes

One process of Pharo at a time uses a store. Another one waits until the first call
is over. Calls in different stores take turns: when one call runs for long, the
others go on beside it.

## The wrong store

What belongs to one store cannot be used in another one. Wasmtime ends the whole
process for some of these mistakes. So each call is checked in Pharo before, and a
`WasmWrongStoreError` is signalled.
