# The WebAssembly test suites

Three test suites are run from Pharo, through this library, for each change in CI:

| Suite | Class | Files |
| --- | --- | --- |
| [WebAssembly](https://github.com/WebAssembly/testsuite) | `WasmSuite` | those at the top level |
| [The component model](https://github.com/WebAssembly/component-model) | `WasmComponentSuite` | those in `test` |
| [Wasmtime](https://github.com/bytecodealliance/wasmtime), its own tests of components | `WasmComponentRegressionSuite` | those in `tests/misc_testsuite/component-model` |

The version of each one is the commit that its class names. The files are not in this
repository, and the script gets them:

```bash
scripts/run_suite.sh <vm> <image> [wasmtime]
```

`WASM_SUITES` can name a folder that keeps the files for the next time.

- [Modules: the result](#modules-the-result)
- [Components: the result](#components-the-result)
- [How it is run](#how-it-is-run)
- [Text that must not parse](#text-that-must-not-parse)
- [What the scripts of components need](#what-the-scripts-of-components-need)
- [The settings of the command](#the-settings-of-the-command)

## Modules: the result

| | Number |
| --- | ---: |
| Files at the top level | 259 |
| Assertions | 62,706 |
| Assertions that hold | 62,702 |
| Assertions that do not hold | 4 |

No file needs a feature that Wasmtime 52.0.1 does not have, or has off. So no file
is left out, and no setting is changed.

The four are texts that must be refused, and that Wasmtime accepts:

| Assertion | The text |
| --- | --- |
| `imports.wast`, lines 744, 748 and 752 | an import that comes after a tag |
| `utf8-invalid-encoding.wast`, line 211 | two underscores in a row in the number of a character, `\u{1__F600}` |

The command `wasmtime compile` accepts these four texts too. They are mistakes of
its parser, and touch only the text form. They are written in
`WasmSuite class >> acceptedTexts`. The script fails when another assertion does
not hold, and also when one of these four begins to hold.

## Components: the result

| | The component model | Wasmtime |
| --- | ---: | ---: |
| Files | 81 | 150 |
| Files of the asynchronous part, in a folder `async` | 48 | 91 |
| Files that are run | 33 | 59 |
| Files where all holds | 26 | 37 |
| Files with an accepted failure | 7 | 22 |

A file with an accepted failure is run too, and the rest of it must hold. The method
`acceptedFailures` of each class says which failure is accepted, how often it happens
in each file, and why. The script fails when there is another failure, and also when
one of these does not happen any more.

| The reason | The component model | Wasmtime |
| --- | --- | --- |
| It needs the asynchronous part, or threads | `binary/binary`, `validation/indicies`, `validation/map`, `values/post-return`, `values/variants` | `resources`, `thread-transparency/*` |
| It needs lists with a fixed length | `binary/binary`, `validation/max-value-size` | `fixed_length_lists` |
| It needs 64-bit memories in components | `values/transcode-memory64` | `memory64`, `strings-memory64` |
| It needs garbage collection in components | | `gc/*` |
| It needs `error-context` | | `error-context-trap-in-post-return` |
| It needs another limit for the size of the values | | `big-strings`, `hostcall-fuel-strings` |
| It needs another limit for the number of resources | | `handle-table-limit`, `handle-table-limit-raised` |
| It needs a module that an instance exports | | `modules` |
| It expects the bits inside a NaN | | `types` |
| It expects a `WasmLinkError`, and gets an instance | | `import`, `instance`, `resources` |

- Wasmtime 52.0.1 has the first five off, and its C API cannot turn on four of them.
  The asynchronous part is always off in this library.
- The C API has no function for the next three.
- WIT does not promise the bits inside a NaN. Pharo loses them when it makes a
  `Float` from 32 bits.
- The last one is decided by this library. Any object of Pharo can be a resource, so
  a component that imports one needs nothing for it. Nor does an empty interface.

When a component cannot be made, nothing can be said about what follows for it. So
this is one failure, and the rest for this component is counted as left out.

The command `wasmtime`, with the same settings, fails in the same files of the
component model. In those of Wasmtime there are five differences:

- `import`, `instance`, `modules` and `types` hold there, for the reasons above
- `issue-15332` holds only here: it needs a function that the command does not have.

## How it is run

1. The script gets the files at the commit.
2. `wasm-tools`, at one version, translates each `.wast` file to a JSON file and
   modules. It is a WebAssembly program, and runs through this library.
3. The class of the suite reads the JSON and does what it says: it makes the modules
   and components, calls their functions, and compares each result, trap and error.
4. When the command `wasmtime` is given, it runs the same files with the same
   settings, and the script compares which files pass.

In the suite for modules, floats are compared by their bits. So a signalling NaN is
not confused with a quiet one.

## Text that must not parse

`assert_malformed` says that a module is not well formed. Some of these modules are
in binary form and some are in text form.

- The binary ones are given to `WasmModule fromBytes:`.
- The text ones are given to `WasmModule fromText:`, thus to the parser of Wasmtime.

Both must signal a `WasmModuleError`. The words of the message are not compared,
because each implementation has its own.

The command `wasmtime wast` 52.0.1 does less here. It does not parse such a text as
a module at all, and counts each one as refused. A text that is correct passes too:

```
(assert_malformed (module quote "(func)") "this is not malformed")
```

So it does not see the four texts above. This is the only difference between its
result and ours for modules.

## What the scripts of components need

- **A host.** Many components import functions and resources from an interface named
  `host`. `WasmComponentScript` gives them, as blocks of Pharo.
- **A store for each instance.** After an error, no component of a store can be
  called again. The command does the same.
- **Settings.** A file can begin with lines such as `;;! component_model_map = false`.
  They are followed when this library has the setting. The files of the component
  model need three settings that Wasmtime has off: `#componentAccessors`,
  `#componentCanonicalNames` and `#componentImplements`.
- **The words of a trap.** They are compared, because they are the words of Wasmtime.

## The settings of the command

- `-O signals-based-traps=n`: as here
- `-W fuel=18446744073709551615`: the instructions are counted, without an end
- `-W max-wasm-stack=1048576`: the same stack
- `--ignore-error-messages`: the words are not compared
- for components, `-W component-model-async=n`, and the settings of each file
