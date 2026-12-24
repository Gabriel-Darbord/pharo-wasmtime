# WASI programs

A compiler for Rust, C or Go can make a whole program instead of a library. Such a
program uses WASI, an interface to the system: arguments, files, clocks. This
project runs programs for the version `wasi_snapshot_preview1`. Compilers call this
target `wasm32-wasip1`, `wasm32-wasi` or `wasip1`.

```smalltalk
| module run |
module := WasmModule fromText: '(module
	(import "wasi_snapshot_preview1" "fd_write" (func $write (param i32 i32 i32 i32) (result i32)))
	(memory (export "memory") 1)
	(data (i32.const 0) "\08\00\00\00\05\00\00\00hello")
	(func (export "_start")
		(drop (call $write (i32.const 1) (i32.const 0) (i32.const 1) (i32.const 100)))))'.
run := module run: WasmProgram new.
{ run status. run outputText } "#(0 'hello')"
```

## What a program gets

By default it gets nothing. A `WasmProgram` says what it gets:

```smalltalk
| folder |
folder := FileLocator temp asFileReference.
WasmProgram new
	name: 'convert';
	arguments: #( '--verbose' 'in.txt' );
	at: 'LANG' put: 'en';
	inputText: 'some text';
	readFolder: folder as: '/data';
	writeFolder: folder as: '/results';
	outputLimit: 1024 * 1024.
```

| Message | Without it |
| --- | --- |
| `arguments:` | no arguments. `name:` is what the program sees as its own name |
| `at:put:` | no environment. The one of the image is never given |
| `input:`, `inputText:` | an empty input |
| `readFolder:as:` | no folder. With it, the program can read what is in the folder |
| `writeFolder:as:` | no folder. With it, it can also change, create and delete |
| `output:`, `errorOutput:` | the outputs are kept in the image. With it, they go to a binary stream |
| `outputLimit:` | 16 MiB for both outputs together |

A program always has the clocks and random numbers. It has no network.

A program can use a folder with all that is in it, and nothing above it: neither
with `..` nor through a symbolic link.

## The end of a program

`run:` answers a `WasmProgramRun`, with `status`, `isSuccess`, `outputText`,
`errorText`, and the same as bytes. A status other than 0 is no error in Pharo. It is
a number from 0 to 4294967295: a program that ends with -1 has the status
4294967295.

A trap or a limit is an error. The limits are those of the store:

```smalltalk
| store module |
store := WasmStore new
	timeLimit: 200 milliSeconds;
	yourself.
module := WasmModule fromText: '(module (memory (export "memory") 1) (func (export "_start") (loop (br 0))))'.
[ module run: WasmProgram new in: store ]
	on: WasmTimeLimitError
	do: [ :error | error class ] "WasmTimeLimitError"
```

A store runs one program, once.

## What to know

- The image answers while a program runs or sleeps, and the time limit holds, also for
  a program that does nothing but ask for files. Both wait for the end of one function
  of WASI. This can take long when it reads or writes one large piece of a file, or
  looks into a folder with thousands of files.
- For that, each function that works with files, arguments or variables is a call to
  Pharo, which takes about 45 microseconds more. Small reads and writes are slow.
- The store holds one more instance for a program that uses one of these functions. It
  counts for `instanceCountLimit:`.
- `writeFolder:as:` has no limit on the size of what is written.
- Do not give a folder that holds a named pipe: a program that opens it blocks the
  image.
- Each write to an output is a call to Pharo. A program that writes each character
  alone is slow.
- A program that closes its output and opens a file, which then has the same number,
  still writes to the output and not to the file.
