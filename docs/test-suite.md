# The WebAssembly test suite

The official [test suite of WebAssembly](https://github.com/WebAssembly/testsuite)
is run from Pharo, through this library, for each change in CI. The version is the
commit that `WasmSuite class >> commit` names.

```bash
scripts/run_suite.sh <vm> <image> [wasmtime]
```

## The result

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

## How it is run

1. The script gets the files at the commit.
2. `wasm-tools`, at one version, translates each `.wast` file to a JSON file and
   modules. It is a WebAssembly program, and runs through this library.
3. `WasmSuite` reads the JSON and does what it says: it makes the modules, calls
   their functions, and compares each result, trap and error.
4. When the command `wasmtime` is given, it runs the same files with the same
   settings, and the script compares which files pass.

Floats are compared by their bits. So a signalling NaN is not confused with a quiet
one.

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
result and ours.

## The settings of the command

- `-O signals-based-traps=n`: as here
- `-W fuel=18446744073709551615`: the instructions are counted, without an end
- `-W max-wasm-stack=1048576`: the same stack
- `--ignore-error-messages`: the words are not compared
