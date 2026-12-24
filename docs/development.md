# Development

## Packages

| Package | Contents |
| --- | --- |
| `Wasmtime` | the library. Its tags are *Library*, *Types*, *Modules*, *Running*, *Programs* and *Errors* |
| `Wasmtime-Examples` | the [three published programs](published-modules.md) |
| `Wasmtime-Development` | the test suite of WebAssembly, the long checks and the measures |
| `Wasmtime-Tests` | the tests |

The baseline loads `Wasmtime` and `Wasmtime-Examples`. For the rest, load the group
`all`:

```smalltalk
Metacello new
	baseline: 'Wasmtime';
	repository: 'github://Gabriel-Darbord/pharo-wasmtime:main/src';
	load: 'all'.
```

## How a call works

- Each call runs as a "future" of the asynchronous part of the C API. Wasmtime runs
  the module on a stack of its own, and gives control back after a slice of fuel, or
  when the module calls a function of Pharo.
- So no block of Pharo runs inside a callback of C. A block runs in the process of
  the caller, between two steps of the call. This is why errors, non-local returns
  and the end of a process work as everywhere in Pharo. The comment of `WasmCall`
  tells the details.
- The process of the caller does not call C itself, because it can be interrupted. A
  `WasmWorker` does. [Signals and the VM](safety.md) says why.
- C calls Pharo in three small functions only, see `WasmRuntime`.
- `WasmLayout` holds the sizes and offsets of the structures of C, and
  `WasmFunctionDeclarations` the signatures of the functions.

## Tests

The tests that need the library, a published program or the command `wasmtime` are
skipped without them. Three environment variables decide:

| Variable | Meaning |
| --- | --- |
| `WASMTIME_DOWNLOAD` | with the value 1, the tests download what they need |
| `WASMTIME_COMMAND` | the command `wasmtime`, to compare with |
| `CI` | a test that would be skipped for one of these reasons fails |

`WasmSurvivalTest` starts the image file in a second VM. Save the image after you
changed the code. `WasmHeaderTest` needs a compiler for C++, with the name `c++`.
`WasmDocumentationTest` runs the examples of these pages.

## Scripts

They need an image with the group `all` that finds the library.

| Script | What it does |
| --- | --- |
| `scripts/run_suite.sh <vm> <image> [wasmtime]` | the [test suite of WebAssembly](test-suite.md) |
| `scripts/check_image.sh <vm> <image>` | 100,000 calls that trap, then 10,000 modules made and dropped. It fails when a result is wrong, when an object of Wasmtime is not freed, or when the memory of the process grows |
| `scripts/check_restart.sh <vm> <image>` | saves an image with modules and running calls, starts it again, and uses them |
| `scripts/measure_settings.sh <wasmtime>` | what the settings [cost](speed.md) |

CI runs the tests and the first three scripts on Linux x64, for Pharo 13, 14 and 15.
They were also run by hand on macOS arm64, and on Linux arm64 with Pharo 14 and the
VM 10.0.5. Nothing was run on Windows.

## Change the version of Wasmtime

1. Change `WasmLibrary class >> version`, and the archives and SHA-256 in
   `WasmDownloader class >> archives`.
2. Download the library, and run `WasmHeaderTest`. It names each size, offset, number
   and signature that is not the same any more.
3. Run the tests and all scripts, on macOS and on Linux.
4. Look at the four texts in `WasmSuite class >> acceptedTexts`: a new parser may
   refuse them.
5. Read the notes of the release. A new kind of trap or of value has to be added.
6. Change the version and the SHA-256 of the command in `.github/workflows/test.yml`.
