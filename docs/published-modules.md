# Three published programs

The package `Wasmtime-Examples` uses three programs that others wrote and
published. None of them is in this repository. Each one is downloaded when you ask
for it, in one version, and refused when its SHA-256 is not the one in the code.

| Class | Program | Language | Origin | Licence |
| --- | --- | --- | --- | --- |
| `WasmQuickJS` | QuickJS-ng 0.18.0 runs JavaScript | C | [releases of quickjs-ng/quickjs](https://github.com/quickjs-ng/quickjs/releases/tag/v0.18.0), `qjs-wasi.wasm` | MIT |
| `WasmEsbuild` | esbuild 0.28.2 translates and bundles JavaScript and TypeScript | Go | [@esbuild/wasi-preview1](https://www.npmjs.com/package/@esbuild/wasi-preview1/v/0.28.2) on npm, from evanw/esbuild | MIT |
| `WasmTools` | wasm-tools 1.264.0 reads and writes WebAssembly | Rust | [releases of bytecodealliance/wasm-tools](https://github.com/bytecodealliance/wasm-tools/releases/tag/v1.264.0), the archive for `wasm32-wasip1` | Apache-2.0 with the LLVM exception, Apache-2.0, or MIT |

## Use them

Download each one once:

```smalltalk
WasmQuickJS new download.
WasmEsbuild new download.
WasmTools new download.
```

The first use compiles the program, which takes up to some seconds. The compiled
code is kept beside it, so the next use is fast, also in another image that has the
same directory `pharo-local`.

JavaScript, in a new engine for each script:

```smalltalk
WasmQuickJS new valueOf: '({ name: "Pharo", year: 2008 }).name' "'Pharo'"
```

From TypeScript to JavaScript:

```smalltalk
WasmEsbuild new translate: 'let n: number = 1' "'let n = 1;
'"
```

The text form of a module, by a module:

```smalltalk
WasmTools new textOf: (WasmModule bytesFromText: '(module (memory 1))') "'(module
  (memory (;0;) 1)
)
'"
```

Each run has a limit of 30 seconds and of 256 MB for each memory. `timeLimit:` and
`memoryLimit:` change them. A program gets only what the method gives it. For
instance `bundle:` lets esbuild read the folder of the file, and nothing else.

`WasmPublishedModuleTest` compares ten runs of the three programs with the command
`wasmtime`: the outputs and the status are the same.

## Use another program

Make a subclass of `WasmPublishedModule`, with the address of the file, its SHA-256
and its version. Look at `WasmQuickJS`: it is the shortest one. Or do it by hand:

```smalltalk
| module run |
module := WasmModule fromFile: '/path/to/program.wasm'.
run := module run: (WasmProgram new arguments: #( '--help' )).
run outputText
```

`WasmModule >> imports` says what a module needs. All imports of
`wasi_snapshot_preview1` are given by `run:`. For the others, see
[Giving functions to a module](pharo-functions.md). A module that begins with the
bytes `0 97 115 109 13 0 1 0` is a component, which this project does not run.
