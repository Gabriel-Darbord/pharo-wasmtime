# Changelog

## Unreleased

- Find the library of Wasmtime 52.0.1 at a given path, in an environment variable or
  in the usual directories. `WasmDownloader` downloads the official release when
  asked, and checks it. Another version is refused.
- Compile modules from bytes, text or a file, read their imports and exports with
  the types, and keep the compiled code in a file.
- Find traps without the signals of the processor, always, because the VM of Pharo
  can end otherwise.
- Call exported functions like blocks, with every type of value and several results.
  Read and change memories, tables and globals. A trap is a `WasmTrap`, with its
  code and the stack of the module.
- Give blocks to a module. An error, a non-local return and the end of a process
  leave the module as they leave a block. A block can call the module again. Another
  process can interrupt a call at any moment.
- Signal an error, before Wasmtime sees it, when something is used with the wrong
  store, or after it was closed or the image was started again.
- Limit the time, the instructions, the memory, the tables and the stack. The image
  answers while a module runs.
- Run WASI programs with the arguments, the environment, the input and the folders
  that they are given. By default they get nothing. The image answers, and the time
  limit holds, while they work with files.
- Add three published programs as examples: QuickJS, esbuild and wasm-tools.
- Show modules, instances, memories and runs of programs in the inspector.
- Run the WebAssembly test suite, and compare the result with the command
  `wasmtime`.
