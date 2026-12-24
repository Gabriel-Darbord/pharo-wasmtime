# Wasmtime for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-wasmtime/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-wasmtime/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Run WebAssembly modules from Pharo, in a sandbox.

Libraries written in Rust, C, Go or Zig can be published as
[WebAssembly](https://webassembly.org) modules: one file that runs on every
system. A module can touch nothing that you did not give it, so you can also run
code that you do not trust, with a limit on its time and on its memory. This
project calls the C API of [Wasmtime](https://wasmtime.dev) from a Pharo image.
It needs no other process and no C compiler.

## Install

Load the project in Pharo 13, 14 or 15:

```smalltalk
Metacello new
	baseline: 'Wasmtime';
	repository: 'github://Gabriel-Darbord/pharo-wasmtime:main/src';
	load.
```

The library of Wasmtime is not in this repository. This downloads the official
release from GitHub, checks it, and puts it in the directory `pharo-local` of your
image:

```smalltalk
WasmDownloader new download.
```

If you have it, say where it is:

```smalltalk
WasmLibrary path: '/path/to/libwasmtime.so'.
```

[The library](docs/library.md) says which version and which systems work.

## Example

A module can be in its binary form or in its text form. An exported function is
called like a block:

```smalltalk
| instance |
instance := (WasmModule fromText: '(module
	(func (export "add") (param i32 i32) (result i32)
		(i32.add (local.get 0) (local.get 1))))') instantiate.
(instance at: 'add') value: 40 value: 2 "42"
```

This module never ends, so it gets 100 milliseconds. The image goes on during that
time and after it:

```smalltalk
| store instance |
store := WasmStore new
	timeLimit: 100 milliSeconds;
	memoryLimit: 16 * 1024 * 1024;
	yourself.
instance := (WasmModule fromText: '(module
	(func (export "turn") (loop (br 0))))') instantiateIn: store.
[ (instance at: 'turn') value ]
	on: WasmTimeLimitError
	do: [ :error | 'stopped' ] "'stopped'"
```

Three published programs are ready to use: QuickJS, written in C, esbuild, written
in Go, and wasm-tools, written in Rust. Here Pharo runs a script in JavaScript,
which can touch neither the image nor the computer:

```smalltalk
WasmQuickJS new download.
WasmQuickJS new valueOf: '[1, 2, 3].map(x => x * x)' "#(1 4 9)"
```

## What it does not do

- It runs core modules, and WASI programs of the version `wasi_snapshot_preview1`.
  It does not run components, which are another format, with WASI 0.2 and later.
- A WASI program has no network.
- To compile a large module stops the image for some seconds. The compiled code can
  be kept in a file.
- It was not run on Windows. The code for Windows is there, and nothing more is
  known.

[The sandbox](docs/sandbox.md) says what is promised and what is not.

## Related projects

- [QuickJS-Pharo](https://github.com/ApptiveGrid/QuickJS-Pharo) runs JavaScript in
  the image with a native library. It is the better choice when JavaScript is all
  that you need: JavaScript and Pharo can call each other there.

## Documentation

- [The library](docs/library.md): where it is looked for, the download, and the
  errors.
- [Modules](docs/modules.md): check, compile and keep them, choose what they may
  use, and when their memory is freed.
- [Calling a module](docs/calling.md): values, memories, tables, globals and traps.
- [Giving functions to a module](docs/pharo-functions.md): blocks, and what an
  error or a non-local return in them does.
- [Limits](docs/limits.md): time, fuel, memory, tables and stack.
- [WASI programs](docs/programs.md): arguments, input, output and folders.
- [Three published programs](docs/published-modules.md): where they come from, and
  how to use another one.
- [The sandbox](docs/sandbox.md): what it promises, and what it does not.
- [Signals and the VM](docs/safety.md): the setting that keeps the image alive.
- [Speed](docs/speed.md): what a call costs, and a computation beside the same in
  Pharo.
- [The WebAssembly test suite](docs/test-suite.md): the result, and how it is run.
- [Development](docs/development.md): the packages, the tests and the scripts.
- [Changelog](CHANGELOG.md)

## Licence

This project has the [MIT](LICENSE) licence. What comes from somewhere else is
downloaded, and is not in this repository:

- Wasmtime has the licence
  [Apache-2.0 with the LLVM exception](https://github.com/bytecodealliance/wasmtime/blob/v52.0.1/LICENSE).
  The declarations of its C API, in `WasmFunctionDeclarations`, are written after
  its headers.
- The [three published programs](docs/published-modules.md) have the licences MIT
  and Apache-2.0.
- The [WebAssembly test suite](https://github.com/WebAssembly/testsuite) has the
  licence Apache-2.0.
