# Development

## Packages

| Package | Contents |
| --- | --- |
| `Wasmtime` | the library. Its tags are *Library*, *Types*, *Modules*, *Interfaces* (the types of WIT), *Running*, *Programs* and *Errors* |
| `Wasmtime-Examples` | the [published programs and components](published-modules.md) |
| `Wasmtime-Development` | the test suites of WebAssembly, the long checks and the measures |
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
- C calls Pharo in five small functions only, see `WasmRuntime`. For a function that a
  component imports, the function only notes what was asked. Pharo answers between two
  steps of the call, as for a module.
- Pharo gives a component a number for each of its objects, see
  `WasmStoreComponents`. The number of an object is free again when the component
  dropped it.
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
`WasmDocumentationTest` runs the examples of these pages. The tests of the components in
the folder `components` need a checkout of the repository: that of Iceberg, or the one
that `GITHUB_WORKSPACE` names.

## Scripts

They need an image with the group `all` that finds the library.

| Script | What it does |
| --- | --- |
| `scripts/run_suite.sh <vm> <image> [wasmtime]` | the three [test suites](test-suite.md) |
| `scripts/check_image.sh <vm> <image> [wasmtime]` | 100,000 calls that trap, 10,000 modules made and dropped, 100,000 resources of components for each way to drop them, and 20,000 random values to a component and back. It fails when a result is wrong, when something is not freed or is freed twice, or when the memory of the process grows |
| `scripts/check_restart.sh <vm> <image>` | saves an image with modules, components and running calls, starts it again, and uses them |
| `scripts/measure_settings.sh <wasmtime>` | what the settings [cost](speed.md) |
| `scripts/measure_values.py <component>` | what the calls of a component [cost](speed.md) from Python |
| `scripts/build_components.sh [--check]` | builds the [components](../components/README.md) with Docker, or compares them with their sources |

CI runs the tests and the first three scripts on Linux x64, for Pharo 13, 14 and 15.
They were also run by hand on macOS arm64. The part for modules was run on Linux arm64
too, with Pharo 14 and the VM 10.0.5. Nothing was run on Windows.

## Change the version of Wasmtime

1. Change `WasmLibrary class >> version`, and the archives and SHA-256 in
   `WasmDownloader class >> archives`.
2. Download the library, and run `WasmHeaderTest`. It names each size, offset, number
   and signature that is not the same any more.
3. Run the tests and all scripts, on macOS and on Linux.
4. Look at the four texts in `WasmSuite class >> acceptedTexts`: a new parser may
   refuse them. Also look at `acceptedFailures` of `WasmComponentSuite` and
   `WasmComponentRegressionSuite`, and take the commit of the new version for the
   second one.
5. Read the notes of the release. A new kind of trap or of value has to be added.
6. Change the version and the SHA-256 of the command in `.github/workflows/test.yml`.
