# Wasmtime for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-wasmtime/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-wasmtime/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Run WebAssembly components and modules from Pharo, in a sandbox.

Libraries written in Rust, C, Go or Python can be published as
[WebAssembly](https://webassembly.org): one file that runs on every system. It can
touch nothing that you did not give it, so you can also run code that you do not
trust, with a limit on its time and on its memory. A module speaks only in numbers.
A component speaks in texts, lists, records and objects, and is used like something
made of Pharo. This project calls the C API of [Wasmtime](https://wasmtime.dev) from a Pharo image.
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

This component is a library written in Rust that reads Markdown. The project
publishes it, and this downloads it once:

```smalltalk
WasmMarkdown new download.
```

`fromFile:` loads a component. Its functions are called like blocks, and take and
answer objects of Pharo:

```smalltalk
| component instance |
component := WasmComponent fromFile: WasmMarkdown new file.
instance := component instantiate.
(instance at: 'render') value: '# Hello' "'<h1>Hello</h1>
'"
```

It got nothing of the image or the computer, and could only compute.
[Components](docs/components.md) shows the rest: resources, functions of Pharo that a
component calls, and errors.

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

Three published programs are ready to use as well: QuickJS, written in C, esbuild, written
in Go, and wasm-tools, written in Rust. Here Pharo runs a script in JavaScript,
which can touch neither the image nor the computer:

```smalltalk
WasmQuickJS new download.
WasmQuickJS new valueOf: '[1, 2, 3].map(x => x * x)' "#(1 4 9)"
```

## What it does not do

- It has WASI 0.2 for components and `wasi_snapshot_preview1` for modules. WASI 0.3 and
  the asynchronous part of the component model, with `future` and `stream`, are not
  there.
- A program has no network, and the interface `wasi:http` is left out.
- After a trap or a limit, a component cannot be called again. Make a new instance.
- It does not write the interface of a component, or a component, for you. The tools of
  each language do.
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
- [Components](docs/components.md): when to take one, how to look at it and call it,
  resources, and functions of Pharo for it.
- [The values of components](docs/component-values.md): which object stands for each
  type of WIT.
- [Limits](docs/limits.md): time, fuel, memory, tables and stack.
- [WASI programs](docs/programs.md): arguments, input, output and folders.
- [Published programs and components](docs/published-modules.md): where they come from,
  and how to use another one.
- [The sandbox](docs/sandbox.md): what it promises, what a component can reach, and what
  is not promised.
- [Signals and the VM](docs/safety.md): the setting that keeps the image alive.
- [Speed](docs/speed.md): what a call costs, and a computation beside the same in
  Pharo.
- [The WebAssembly test suites](docs/test-suite.md): the results, and how they are run.
- [Development](docs/development.md): the packages, the tests and the scripts.
- [Changelog](CHANGELOG.md)

## Licence

This project has the [MIT](LICENSE) licence. The compiled components in the folder
`components` also hold code of others, and [their licences](components/LICENSES.md) are
beside them. Everything else that comes from somewhere else is downloaded, and is not in
this repository:

- Wasmtime has the licence
  [Apache-2.0 with the LLVM exception](https://github.com/bytecodealliance/wasmtime/blob/v52.0.1/LICENSE).
  The declarations of its C API, in `WasmFunctionDeclarations`, are written after
  its headers.
- The [three published programs](docs/published-modules.md) have the licences MIT
  and Apache-2.0.
- The test suites of [WebAssembly](https://github.com/WebAssembly/testsuite) and of the
  [component model](https://github.com/WebAssembly/component-model) have the licence
  Apache-2.0, and the one of Wasmtime has the licence of Wasmtime.
