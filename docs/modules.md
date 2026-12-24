# Modules

A `WasmModule` is checked and compiled code. It has no state. To run it, make an
instance, as many as you want.

## Make a module

```smalltalk
WasmModule fromText: '(module)'.
WasmModule fromBytes: #[ 0 97 115 109 1 0 0 0 ].
```

`fromFile:` reads both forms. A module that is not valid signals a
`WasmModuleError`, which says where the mistake is. `WasmModule validate:` checks
bytes without compiling them, and signals the same error.

## Imports and exports

A module says what it needs and what it gives, with the types:

```smalltalk
| module |
module := WasmModule fromText: '(module
	(import "env" "log" (func (param i32)))
	(memory (export "memory") 1))'.
module imports collect: [ :each | { each moduleName. each name. each type } ].
module exports collect: [ :each | { each name. each type } ].
```

The inspector shows them in a table. For an instance it shows what is exported, and
for a memory it shows the bytes and the texts in it.

## Keep the compiled code

To compile a large module takes some seconds, and the image waits. The compiled
code can be read again in some milliseconds:

```smalltalk
| file |
file := FileLocator temp / 'empty.cwasm'.
(WasmModule fromText: '(module)') saveCompiledTo: file.
WasmModule fromCompiledFile: file.
```

Such a file works with the same version of Wasmtime, the same kind of processor
and the same configuration. Otherwise it is refused with a `WasmModuleError`.

**Only read compiled files that you made yourself.** They hold code of the
processor, and nothing checks what this code does. The sandbox begins with a
module in its binary or text form.

## Choose what modules may use

An engine compiles modules with one configuration. Most programs need only the
default one, and never name it.

```smalltalk
| engine |
engine := WasmEngine configuredWith: [ :configuration |
	configuration
		stackSize: 256 * 1024;
		isOptimized: false;
		disable: #simd;
		disable: #relaxedSimd ].
WasmModule fromText: '(module)' engine: engine.
```

- `isOptimized: false` compiles faster, and the code is slower.
- `disable:` and `enable:` take a proposal of WebAssembly, see
  `WasmConfiguration class >> features`. The others stay as Wasmtime has them. Four of
  them are for components: `#componentMaps` is on, and `#componentAccessors`,
  `#componentCanonicalNames` and `#componentImplements` are off.
- `isMetered: false` gives faster code that **nothing can stop**: see
  [Limits](limits.md).

A module and its store must have the same engine. If not, a `WasmWrongStoreError`
is signalled.

## When memory is freed

What Wasmtime made is freed when Pharo collects the object that stands for it.
Nothing has to be closed. `WasmModule >> close` and `WasmStore >> close` free it at
once.

A store keeps all its instances until the store itself goes away. So for many
short uses of a module, make a store for each of them. `instantiate` and
`instantiateWith:` do that.

## After the image was saved and started again

The memory of Wasmtime is not in the image. When the image starts again, each
module, component, store, instance and resource of before signals a `WasmClosedError`
when it is used, and nothing else happens. A call that ran during the save ends with the same error.
Make the modules again, for example from their compiled code.
