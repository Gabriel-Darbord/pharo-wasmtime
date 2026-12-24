# Giving functions to a module

A module can call only the functions that you give it. Each one is a block:

```smalltalk
| instance |
instance := (WasmModule fromText: '(module
	(import "env" "max" (func $max (param i32 i32) (result i32)))
	(func (export "run") (result i32) (call $max (i32.const 3) (i32.const 8))))')
	instantiateWith: [ :imports | imports at: 'env' at: 'max' do: [ :a :b | a max: b ] ].
(instance at: 'run') value "8"
```

The type is the one that the module asks for. The block gets one argument for each
parameter. It answers one object for one result, and an array for several. An
answer that does not fit the type signals a `WasmArgumentError`.

When an import is missing, or is of another type, a `WasmLinkError` is signalled
and nothing runs.

## Texts and structures

A module gives a text as its address and its size in the memory. With
`withMemoryDo:`, the block gets this memory first:

```smalltalk
| log instance |
log := OrderedCollection new.
instance := (WasmModule fromText: '(module
	(import "env" "print" (func $print (param i32 i32)))
	(memory (export "memory") 1)
	(data (i32.const 8) "hello")
	(func (export "run") (call $print (i32.const 8) (i32.const 5))))')
	instantiateWith: [ :imports |
		imports at: 'env' at: 'print' withMemoryDo: [ :memory :offset :size |
			log add: (memory stringAt: offset size: size) ] ].
(instance at: 'run') value.
log asArray "#('hello')"
```

It is the memory that the module exports under the name `memory`, as compilers do.

## The exports of another module

`at:at:put:` gives one export of an instance to another module, and `at:putAll:`
gives all of them. Both must live in the same store:

```smalltalk
| store numbers user |
store := WasmStore new.
numbers := (WasmModule fromText: '(module (func (export "seven") (result i32) (i32.const 7)))') instantiateIn: store.
user := (WasmModule fromText: '(module
	(import "numbers" "seven" (func $seven (result i32)))
	(func (export "eight") (result i32) (i32.add (call $seven) (i32.const 1))))')
	instantiateIn: store
	with: [ :imports | imports at: 'numbers' putAll: numbers ].
(user at: 'eight') value "8"
```

## What happens when a block does not answer

A block runs in the process that called the module. So everything that can leave a
block in Pharo works here:

| In the block | What happens |
| --- | --- |
| An error | It goes through the module. The same error, not a copy, comes out of the call. A handler around the call can handle, resume or retry it. |
| A non-local return, `^` | The method returns. |
| The process is ended | The `ensure:` blocks run, and the process ends. |
| Another process interrupts it, as `valueWithin:onTimeout:` does | The same as for an error. This works at any moment, also while a module runs that the block called. |
| The block calls the module again | This works, also in the same instance. A trap in the inner call is an error like any other in the block. |

When a block is left, the rest of the call is dropped. The module does not continue
and does not see the error. Its functions have no `ensure:`. So its memory stays as
it was at that moment, perhaps in the middle of a change. If this matters, make a
new instance.

```smalltalk
| instance |
instance := (WasmModule fromText: '(module
	(import "env" "divide" (func $divide (param i32)))
	(func (export "run") (call $divide (i32.const 0))))')
	instantiateWith: [ :imports | imports at: 'env' at: 'divide' do: [ :n | 1 / n ] ].
[ (instance at: 'run') value ]
	on: ZeroDivide
	do: [ :error | error class ] "ZeroDivide"
```

## After a timeout

`timeLimit:` of the store is the best way to limit a call. `valueWithin:onTimeout:`
works too, but Pharo evaluates its second block on top of the interrupted call.
Wasmtime can do nothing else in this store until the call is left. So use the store
after the timeout, not in its block, where it signals a `WasmError`:

```smalltalk
| instance answer |
instance := (WasmModule fromText: '(module
	(func (export "turn") (loop (br 0)))
	(func (export "one") (result i32) (i32.const 1)))') instantiate.
answer := [ (instance at: 'turn') value ]
	valueWithin: 50 milliSeconds
	onTimeout: [ #timeout ].
{ answer. (instance at: 'one') value } "#(#timeout 1)"
```

The store stays in use while the second block runs. Another process that calls
something in it waits until this block is over. Other stores go on.

## A block must not wait for its own store

A store is used by one process at a time, also while a module waits for a block. If
the block waits for another process, and that process calls something in the same
store, both wait forever.

The same holds for a process that is suspended during a call, by a debugger or the
process browser: it keeps its store until it goes on or is ended. A process that
waits for this store can be ended, and other stores go on.

## What a block opens

A block runs with all the rights of Pharo. The module chooses the arguments. So a
block that opens a file must check the name first, for example. [The
sandbox](sandbox.md) ends where your blocks begin.
