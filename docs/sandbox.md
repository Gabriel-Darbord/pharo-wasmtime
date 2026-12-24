# The sandbox

A module of WebAssembly can compute, and nothing else. It has no way to name a
file, an address of the process, or an object of Pharo that nobody gave it. This
page says what follows from that, and what does not.

## What is promised

| A module | What happens |
| --- | --- |
| reads or writes outside its memory | a `WasmTrap` with the code `#memoryOutOfBounds` |
| calls itself without an end | a `WasmTrap` with the code `#stackOverflow` |
| never ends | a `WasmTimeLimitError`, when the store has a time limit |
| asks for 10 GB of memory | a `WasmLimitError`, or -1 when it asks while it runs |
| opens a file in a folder that was not given | the program gets an error of WASI, and no file |
| needs a function that was not given | a `WasmLinkError`, and nothing runs |

After each of these, the image goes on, and other modules are not touched.
`WasmSandboxTest` checks them.

The promise is that of [Wasmtime](https://docs.wasmtime.dev/security.html). This
project adds the limits, and checks each address and each value that it reads for a
module.

## What you must do

- **Set a time limit.** There is none at the beginning. See [Limits](limits.md).
- **Set a lower limit of memory.** 1 GiB for each memory is much for a plugin.
- **Check what your blocks get.** A block that you give to a module runs with all
  the rights of Pharo, and the module chooses its arguments.
- **Do not trust results.** A module can answer wrong numbers, or a text that is
  dangerous somewhere else, for example in a page or in a command.
- **Give few folders**, and only for reading if this is enough.
- **Never read compiled code of somebody else.** `WasmModule fromCompiledFile:` and
  `fromCompiledBytes:engine:` do not check it. It can do everything that the image
  can do.

## What is not promised

- **Compiling has no limit.** It happens before the store and its limits exist. A
  module made for it can take much time and memory, and the image waits. For modules
  of strangers, refuse files that are too large before you compile them.
- **The image can wait** in the cases that [Limits](limits.md) lists.
- **Files.** A program that can write in a folder can fill the disk. What it writes
  can be wrong or dangerous.
- **Secrets in the same process.** A module can measure time, if it has a clock.
  Attacks that learn from the time which data the processor used are not excluded.
  Wasmtime protects against some of them.
- **Mistakes in Wasmtime.** They are rare, but they exist: see its
  [security advisories](https://github.com/bytecodealliance/wasmtime/security/advisories).
  This project uses one version, so a correction comes with a new version of this
  project. For code of an enemy, use a second barrier: another process with few
  rights, or another computer.
- **Mistakes in this project.** It reads the memory of C from Pharo, where a
  mistake can end the VM.

## Tested with

The [WebAssembly test suite](test-suite.md) checks that modules do what the
standard says. `scripts/check_image.sh` makes 100,000 calls that trap, mixed with
errors of Pharo, garbage collections, sockets and timers, and 10,000 modules that
are made and dropped. [Development](development.md) says where this was run.
