# The values of components

A component says its types in WIT. This table says which object of Pharo stands for
each of them, in both directions.

| Type of WIT | A function of a component takes | Pharo gets |
| --- | --- | --- |
| `bool` | `true` or `false` | the same |
| `u8`, `u16`, `u32`, `u64` | an integer that fits, from 0 | an integer |
| `s8`, `s16`, `s32`, `s64` | an integer that fits, with its sign | an integer |
| `f32`, `f64` | any number | a `Float` |
| `char` | a `Character` of Unicode, no surrogate | a `Character` |
| `string` | a string | a string |
| `list<u8>` | a `ByteArray`, or any ordered collection of numbers from 0 to 255 | a `ByteArray` |
| `list<t>` | an array, or any other ordered collection | an array |
| `tuple<a, b>` | an array with as many elements | an array |
| `record` | a dictionary with one key for each field | an `OrderedDictionary` with symbols as keys, in the order of the fields |
| `enum` | the symbol of the case | a symbol |
| `variant` | `#case`, or `#case -> value` for a case that has one | the same |
| `option<t>` | `nil` for none, or the value | the same |
| `option<option<t>>` | `nil` for none, `WasmSome of: nil` for some(none), `WasmSome of: value` | the same |
| `result<a, b>` inside another value | `WasmResult ok: value` or `WasmResult failedWith: value` | the same |
| `flags` | a collection of symbols | a `Set` of symbols |
| `map<k, v>` | a dictionary | a `Dictionary` |
| `own<r>`, `borrow<r>` of the component | a `WasmResource` | a `WasmResource` |
| `own<r>`, `borrow<r>` of Pharo | the object itself | the object itself |

Names stay as WIT writes them: the field `first-name` has the key `#'first-name'`.
Where Pharo gives a value, a string is as good as a symbol.

## The result of a function

A function whose own type is a `result` works as a method of Pharo does:

- when all went well, it answers the value, or `nil` when the type has none
- when something went wrong, it signals a `WasmResultError`, and `value` is what the
  component said about it.

The component goes on after such an error. It is an answer like any other.

A block of Pharo that a component calls answers the plain value when all went well.
To say that something went wrong, it answers `WasmResult failedWith: value`, or
`WasmResult failed` when the type has no value there. An error of Pharo in the block
is something else: it [ends the call](components.md#errors).

## A wrong value

A value that does not fit signals a `WasmValueError`, which is a
`WasmArgumentError`. It says where the wrong part is:

```smalltalk
| instance |
instance := (WasmComponent fromText: '(component
	(core module $code
		(memory (export "memory") 1)
		(func (export "realloc") (param i32 i32 i32 i32) (result i32) i32.const 16)
		(func (export "size") (param i32 i32) (result i32) local.get 1))
	(core instance $code (instantiate $code))
	(func (export "size") (param "names" (list string)) (result u32)
		(canon lift (core func $code "size")
			(memory (core memory $code "memory")) (realloc (core func $code "realloc")))))') instantiate.
[ (instance at: 'size') value: #( 'one' 2 ) ]
	on: WasmValueError
	do: [ :error | error messageText ]
	"'argument 1 (names), element 2: 2 is not a value of type string.'"
```

- The component does not run then, and can be called again.
- Nothing is converted without a word: 300 is no `u8`, -1 is no `u32`, and 1 is no
  `string`. Only numbers for `f32` and `f64` are rounded. A number too large for an
  `f32` becomes infinity.
- A record with a field that is missing, or with one that WIT does not know, is
  wrong too.
- When the answer of a block of Pharo is wrong, the error is signalled where the
  component was called.

## What to know

- A `Float` of Pharo has 64 bits. The bits inside a NaN are not kept, since WIT does
  not promise them.
- A `string` is copied, and so is each other value. A component never sees the
  memory of Pharo.
- `future`, `stream` and `error-context` belong to the asynchronous part of the
  component model. A component that uses them is refused when it is compiled.

## Large data

A component can give at most 128 MiB at once, as Wasmtime counts it. More is a
`WasmTrap` with the code `#hostcallFuelExhausted`.

- Each value in a list or a tuple counts 48 bytes, even a `u8`. So a `list<u8>` that a
  component gives has at most 2,796,202 bytes.
- A field of a record counts 72 bytes and the length of its name. A list of large
  records stops much earlier than a list of numbers.
- A `string` counts its bytes in the memory of the component. In a list, it counts the
  48 bytes as well.
- What Pharo gives to a component is not counted.

For a larger file or image, let the component give it in pieces: with a function that
takes a position and a size, or with a resource that has a method to read the next
piece. A program of WASI can also write it to a file in a folder that you give.
