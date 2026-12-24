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
- Load WebAssembly components with `WasmComponent`, and read their description: what they
  need and what they offer, with the types of WIT. A module in the place of a component,
  and the other way round, is an error that says so.
- Call the functions of a component with objects of Pharo, and get objects back, for each
  type of WIT that is not asynchronous. The error for a wrong value names the place in it.
- Use the resources of a component like objects, and give objects of Pharo to a component
  as resources. Each one is dropped once.
- Answer the imports of a component with blocks, or a whole interface with one object. An
  error in a block reaches the caller as it was.
- Give WASI 0.2 to a component with the same `WasmProgram` as to a module. The network and
  `wasi:http` are left out.
- Add two components as examples, with their sources and the script that builds them:
  Markdown, written in Rust, and QR codes, written in C.
- Show modules, components, instances, memories and runs of programs in the inspector.
- Run the WebAssembly test suite, and the test suites for components of WebAssembly and of
  Wasmtime. Compare the results with the command `wasmtime`.
- Compare random values of each type of WIT with the command `wasmtime`, and count the
  resources that are made and dropped.
