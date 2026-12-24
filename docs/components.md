# Components

A module speaks only in numbers. A component is made of modules, and has a
description of what it needs and what it offers, in a language called
[WIT](https://component-model.bytecodealliance.org/design/wit.html): functions with
texts, lists, records and resources. Pharo reads this description. So a function of a
component takes and answers objects of Pharo:

```smalltalk
| component instance |
component := WasmComponent fromText: '(component
	(core module $code
		(memory (export "memory") 1)
		(data (i32.const 0) "\08\00\00\00\05\00\00\00Hello")
		(func (export "hello") (result i32) i32.const 0))
	(core instance $code (instantiate $code))
	(func (export "hello") (result string)
		(canon lift (core func $code "hello") (memory (core memory $code "memory")))))'.
instance := component instantiate.
(instance at: 'hello') value "'Hello'"
```

You do not write such a text by hand. `fromFile:` reads what a compiler made. This
page uses short texts, so that each example runs as it is.

## A module or a component

| | Module | Component |
| --- | --- | --- |
| Values | numbers. Texts go through the memory, by hand | all types of WIT |
| What it needs and offers | names, with numbers | WIT, with names for all things |
| System | WASI programs of the version `wasi_snapshot_preview1` | WASI 0.2 |
| Tools | almost each compiler | `cargo component` or `wit-bindgen` for Rust, C and C++, `componentize-py` for Python, `jco` for JavaScript, TinyGo for Go |
| After a trap | the instance can be called again | make a new instance |

- Take a component when you can choose, and when it takes or gives more than
  numbers.
- Take a module when there is only a module, when it is a small computation on
  numbers, or when Pharo must see its memory.
- A file says itself which one it is. The wrong class signals a `WasmModuleError`
  that names the right one.

## Look at it

`imports` and `exports` are dictionaries of types by name, and `wit` answers the
description as a text. The inspector shows the three of them.

```smalltalk
| component |
component := WasmComponent fromText: '(component
	(import "add" (func (param "a" u32) (param "b" u32) (result u32))))'.
(component imports at: 'add') printString "'func(a: u32, b: u32) -> u32'"
```

Keep the compiled code of a large component with `saveCompiledTo:`, as for [a
module](modules.md#keep-the-compiled-code). It has the same rule: only read compiled
files that you made yourself. A component that exports resources is compiled twice,
because this project adds a function to it that drops them.

## Call it

An instance answers functions, interfaces and resources by name:

```smalltalk
| instance |
instance := (WasmComponent fromText: '(component
	(core module $code (func (export "add") (param i32 i32) (result i32) (i32.add (local.get 0) (local.get 1))))
	(core instance $code (instantiate $code))
	(func $add (param "a" u32) (param "b" u32) (result u32) (canon lift (core func $code "add")))
	(instance $numbers (export "add" (func $add)))
	(export "my:app/numbers@1.0.0" (instance $numbers)))') instantiate.
((instance at: 'my:app/numbers') at: 'add') value: 40 value: 2 "42"
```

- The version in a name can be left out when there is one version only.
- `instance at: 'my:app/numbers' at: 'add'` does the same in one message.
- [The values of components](component-values.md) says which object stands for each
  type.

## Resources

A resource is a thing that one side keeps, and that the other side only names: an
open document, for example.

### Those of the component

Pharo gets a `WasmResource`. It is used like an object: its methods are there by
name, and the class of the resource makes a new one.

```smalltalk
| instance thing |
instance := (WasmComponent fromText: '(component
	(type $r (resource (rep i32)))
	(core func $new (canon resource.new $r))
	(core module $code
		(import "" "new" (func $new (param i32) (result i32)))
		(func (export "new") (param i32) (result i32) (call $new (local.get 0)))
		(func (export "read") (param i32) (result i32) (local.get 0)))
	(core instance $code (instantiate $code (with "" (instance (export "new" (func $new))))))
	(export $thing "thing" (type $r))
	(func (export "[constructor]thing") (param "number" u32) (result (own $thing)) (canon lift (core func $code "new")))
	(func (export "[method]thing.read") (param "self" (borrow $thing)) (result u32) (canon lift (core func $code "read"))))') instantiate.
thing := (instance at: 'thing') value: 7.
(thing at: 'read') value. "7"
thing close.
thing isOpen "false"
```

- `close` drops the resource, and its destructor runs. Without `close`, the garbage
  collector of Pharo does it: the resource is dropped before the next call in its
  store. A resource is dropped once.
- When a function takes `own<thing>`, the component has the resource from then on,
  and it is closed for Pharo. With `borrow<thing>`, Pharo keeps it.
- A closed resource is a wrong value for each function that needs it: a `WasmValueError`
  says so.
- A static function belongs to the class: `(instance at: 'thing') at: 'merge'`.

### Those of Pharo

Any object can be a resource for a component that imports one. The component gets a
number, and each function of yours gets the object. When the component drops an
object that it has for good, `'[resource-drop]thing'` or `dropThing:` is told, once.

- An object that you give twice is dropped twice.
- When the component gives an object back for good, nothing is dropped.
- When the instance cannot run any more, or at `store close`, Pharo drops what is
  left. When nobody closes the store and it is garbage collected, nothing is told. So
  send `close` to the store when something outside Pharo hangs on it.

## Give it functions

A component gets only what you give it. When something is missing, a `WasmLinkError`
names all of it, and nothing runs. A function is a block:

```smalltalk
| instance |
instance := (WasmComponent fromText: '(component
	(import "count" (func $count (param "number" u32) (result u32)))
	(core func $count (canon lower (func $count)))
	(core module $code
		(import "" "count" (func $count (param i32) (result i32)))
		(func (export "run") (result i32) (call $count (i32.const 3))))
	(core instance $code (instantiate $code (with "" (instance (export "count" (func $count))))))
	(func (export "run") (result u32) (canon lift (core func $code "run"))))')
	instantiateWith: [ :given | given at: 'count' do: [ :number | number * 2 ] ].
(instance at: 'run') value "6"
```

For an interface there are two ways, and a block goes before the object:

```smalltalk
| component byBlock byObject |
component := WasmComponent fromText: '(component
	(import "my:app/log" (instance $log (export "add" (func (param "number" u32)))))
	(core func $add (canon lower (func $log "add")))
	(core module $code
		(import "" "add" (func $add (param i32)))
		(func (export "run") (call $add (i32.const 3))))
	(core instance $code (instantiate $code (with "" (instance (export "add" (func $add))))))
	(func (export "run") (canon lift (core func $code "run"))))'.
byBlock := OrderedCollection new.
((component instantiateWith: [ :given |
	given at: 'my:app/log' at: 'add' do: [ :number | byBlock add: number * 2 ] ]) at: 'run') value.
byObject := OrderedCollection new.
((component instantiateWith: [ :given |
	given at: 'my:app/log' put: byObject ]) at: 'run') value.
{ byBlock asArray. byObject asArray } "#(#(6) #(3))"
```

The object gets a message for each function. The names of the function and of its
parameters make the selector:

| In WIT | Message |
| --- | --- |
| `log: func(level: string, message: string)` | `log:message:` to the object |
| `is-empty: func() -> bool` | `isEmpty` to the object |
| `constructor(size: u32)` of the resource `blob` | `newBlob:` to the object. It answers the blob, any object |
| `read: func(count: u32)` of the resource `blob` | `read:` to the blob |
| `merge: static func(left: blob, right: blob)` of the resource `blob` | `blobMerge:right:` to the object |
| the end of a `blob` | `dropBlob:` to the object, if it has this method |

**Give an object that you made for this.** The component chooses the names of the
functions, and so the messages. Methods that come from `Object` are not reached. All
others are, also those that you did not think of.

An interface that needs a module instead of functions gets a `WasmModule`, with
`given at: name put: aModule`.

## Errors

| What happens | What the caller gets | Can the component be called again |
| --- | --- | --- |
| a wrong argument | a `WasmValueError` | yes |
| the function answers the error of a `result` | a `WasmResultError` | yes |
| an error, a non-local return or the end of a process in a block of Pharo | the same as [for a module](pharo-functions.md#what-happens-when-a-block-does-not-answer): the error itself, not a copy | no |
| the component traps | a `WasmTrap` with a `code` | no |
| a limit of the store | the same errors as [for a module](limits.md) | no |

This is the largest difference to a module. When a call ends in the middle, nobody
knows what the component left half done. The component model forbids to call it
again, and Wasmtime applies this to all components of the store. So each of them
signals a `WasmClosedError` from then on. Make a new instance: it gets a new store,
and it takes little time, since the code is compiled already.

The destructors of its own resources do not run any more then. They are only memory
of the instance, and go with it. The objects of Pharo that it had are dropped, each
once.

## Components written in Python or JavaScript

[componentize-py](https://github.com/bytecodealliance/componentize-py) and
[jco](https://github.com/bytecodealliance/jco) make a component from a script and an
interface in WIT:

```wit
package demo:words;

interface counting {
    record word { text: string, times: u32 }
    count: func(text: string) -> list<word>;
}

world words {
    export counting;
}
```

The component holds the whole interpreter of the language, 10 to 20 MB. The interpreter
imports WASI, also when the script does not use it. So give an empty program: it has no
files, no arguments and no environment. A folder or an input for the script goes there too.

```smalltalk
instance := (WasmComponent fromFile: '/path/to/words.wasm')
	instantiateWith: [ :given | given addProgram: WasmProgram new ].
(instance at: 'demo:words/counting' at: 'count') value: 'the cat and the dog'.
```

The answer is an array of dictionaries, with the keys `#text` and `#times`. To compile
such a component takes some seconds: keep the [compiled code](#look-at-it). A component
that imports `wasi:http` signals a `WasmLinkError`. For `jco componentize`, the options
`--disable http fetch-event` leave it out.
