# Speed

Measured in December 2026 with Wasmtime 52.0.1, in Pharo 14 on macOS, on an Apple
laptop (arm64). Take them as orders of size, and measure on your computer:

```smalltalk
WasmBenchmark new run
```

`WasmBenchmark` is in the group `Development` of the baseline. Each number is the
median of seven rounds.

## Calls

| What | Time |
| --- | ---: |
| Pharo calls a function without arguments | 3.0 microseconds |
| Pharo calls a function with two numbers and a result | 3.2 microseconds |
| The module calls a block of Pharo with a number and a result | 26 microseconds |

A block is eight times slower than a function, because the module is stopped
and continued around it. So give a module much work in one call, and do not call
Pharo in its inner loops.

A WASI program pays more for each function that works with files, arguments or
variables: about 45 microseconds, and the time of the function itself. Pharo is asked
each time, so that the image goes on: see [WASI programs](programs.md).

## Calls with a component

The same work with a component, with a module where Pharo writes and reads the memory by
hand, and with the same component in Python:

| What | Component | Module, by hand | Python |
| --- | ---: | ---: | ---: |
| Add two numbers | 5.4 microseconds | 3.8 microseconds | 11 microseconds |
| Give a text of 16 characters back | 9.0 microseconds | 22 microseconds | 12 microseconds |
| Give a list of 100,000 numbers back | 6.3 milliseconds | 12 milliseconds | 109 milliseconds |

- A component costs a little more for each call, and less as soon as there is a text or
  a list. With a module, each of these takes several calls.
- Python is measured with the package `wasmtime` 51.0.0, the newest one that was
  published: `scripts/measure_values.py`. It uses the same C API.
- The first two columns are part of `WasmBenchmark`.

## The start of a module

| What | Time |
| --- | ---: |
| Compile a module of five small functions | 0.7 milliseconds |
| Load the same module from its compiled code | 0.06 milliseconds |
| Make an instance of it, with a store of its own | 0.03 milliseconds |
| Compile QuickJS, 1.6 MB | 146 milliseconds |
| Load QuickJS from its compiled code | 1.1 milliseconds |
| Compile esbuild, 20 MB | 1.9 seconds |
| Load esbuild from its compiled code | 13 milliseconds |
| Compile wasm-tools, 16 MB | 1.5 seconds |
| Load wasm-tools from its compiled code | 13 milliseconds |
| Compile the component `markdown.wasm`, 253 kB | 140 milliseconds |
| Load `markdown.wasm` from its compiled code | 0.6 milliseconds |

An instance is cheap. Make a new one for each use when you want the module to
begin again with a clean memory.

## Computations

The same algorithm, written in WebAssembly and in Pharo:

| What | In the module | Without limits | In Pharo |
| --- | ---: | ---: | ---: |
| The 32nd Fibonacci number by recursion | 14 ms | 7.2 ms | 19 ms |
| The primes below 10 million with a sieve | 19 ms | 18 ms | 125 ms |

The first one is nothing but calls, which the VM of Pharo does well. The second one
is loops that read and write bytes, where Pharo checks and converts each value.

"Without limits" is the setting `isMetered: false`. Then nothing can stop the
module: see [Limits](limits.md).

## What the safe settings cost

This needs an engine with signals, which must not run in Pharo: see
[Signals and the VM](safety.md). So a script measures it with the command
`wasmtime`:

```bash
scripts/measure_settings.sh /path/to/wasmtime
```

| Settings | Calls | Loops over a memory |
| --- | ---: | ---: |
| Traps found with signals, no limits (not possible in Pharo) | 0.90 s | 0.66 s |
| Traps found by the code, no limits (`isMetered: false`) | 0.90 s | 0.63 s |
| Traps found by the code, with limits (the default here) | 1.72 s | 0.71 s |

- The setting that keeps the image alive costs nothing that can be measured here.
- The limits cost about 10% in loops, and up to twice the time in code that is
  nothing but small calls. Each function counts what it executes.
