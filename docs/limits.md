# Limits

The limits belong to a store. They hold for all modules in it together.

| Limit | Message to the store | At the beginning | Error |
| --- | --- | --- | --- |
| Time of a call | `timeLimit:` | none | `WasmTimeLimitError` |
| Instructions | `fuel:` | none | `WasmOutOfFuelError` |
| Size of each memory | `memoryLimit:` | 1 GiB | `WasmLimitError` |
| Elements of each table | `tableLimit:` | 10 million | `WasmLimitError` |
| Number of instances | `instanceCountLimit:` | 100 | `WasmLimitError` |
| Number of tables | `tableCountLimit:` | 100 | `WasmLimitError` |
| Number of memories | `memoryCountLimit:` | 10 | `WasmLimitError` |

The stack belongs to the engine, because the code is compiled for it:
`WasmConfiguration >> stackSize:`, 1 MiB at the beginning. A recursion that needs
more is a `WasmTrap` with the code `#stackOverflow`.

**There is no time limit until you set one.** For a module that you do not trust,
set the time and the memory:

```smalltalk
| store instance |
store := WasmStore new
	timeLimit: 2 seconds;
	memoryLimit: 16 * 1024 * 1024;
	yourself.
instance := (WasmModule fromText: '(module
	(memory 1)
	(func (export "grow") (result i32) (memory.grow (i32.const 1000))))') instantiateIn: store.
(instance at: 'grow') value "-1"
```

## Time

The time is that of the clock, for one call from Pharo, with the blocks of Pharo
that the module calls. A call from inside such a block does not get more time than
the call around it.

A block of Pharo is not interrupted. The time is looked at when the block is over.

After a `WasmTimeLimitError` the instance can be called again, but its memory is as
the module left it, perhaps in the middle of a change.

## The image during a call

The image answers while a module runs. A module works in slices of 10 million
instructions, which take some milliseconds. After each one, and after each
block of Pharo that the module calls, the other processes of Pharo get their turn,
and the time limit is checked. The process that called the module can also be ended
or interrupted from outside, at any moment.

It does not answer:

- while a module is compiled
- during one instruction that does much work, such as `memory.fill` over a whole
  memory. The largest memory allowed bounds this time.
- during one function of WASI that takes long: one read or write of a large piece of
  a file, or one look into a folder with thousands of files. Many short ones do not
  matter, because the image goes on after each
- when the engine was made with `isMetered: false`. Then nothing can stop a call,
  and `timeLimit:` and `fuel:` signal an error.

## Fuel

Fuel is the number of instructions that may be executed, about. Unlike the time, it
is the same on every computer and in every run. It is for tests, and for programs
that must give the same result everywhere.

```smalltalk
| store instance |
store := WasmStore new.
instance := (WasmModule fromText: '(module (func (export "turn") (loop (br 0))))') instantiateIn: store.
store fuel: 10000.
[ (instance at: 'turn') value ]
	on: WasmOutOfFuelError
	do: [ :error | store fuel ] "0"
```

`fuel:` can be sent again to give more.

## Memory

A module that is instantiated with more than the limit signals a `WasmLimitError`.
When it asks for more while it runs, WebAssembly says that the instruction
`memory.grow` answers -1, and the module decides what to do.

The limit is for each memory, and each table. The number of memories and instances
is limited too. The largest use of memory is the product of these.

A module that is compiled uses memory and time that no limit bounds. See
[The sandbox](sandbox.md).
