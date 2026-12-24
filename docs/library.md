# The library

This project needs the native library of Wasmtime, in one version. The error
messages and `WasmLibrary version` name it.

## Where it is looked for

In this order:

1. the path that you gave with `WasmLibrary path:`
2. the path in the environment variable `WASMTIME_LIBRARY`
3. the directory where `WasmDownloader` puts it
4. the directories where package managers put libraries, such as `/usr/local/lib`

A path can name the file, or the directory of an unpacked release. The first two
are your choice: when nothing is there, you get an error, and the next ones are not
tried.

## The download

Nothing is downloaded before you ask for it:

```smalltalk
WasmDownloader new download.
```

It takes the archive of the C API from the
[releases of Wasmtime](https://github.com/bytecodealliance/wasmtime/releases), and
refuses it when its SHA-256 is not the one in the code. It keeps the library, its
headers and its licence, in `pharo-local/wasmtime` beside the image.

On macOS and Linux the command `tar` of the system unpacks the archive. On Linux it
needs the program `xz`, which is in the package `xz-utils` or `xz`.

If the computer has no network, copy the archive to it:

```smalltalk
WasmDownloader new install: '/path/to/wasmtime-v52.0.1-x86_64-linux-c-api.tar.xz'.
```

## Systems

| System | Archive | Tests |
| --- | --- | --- |
| Linux x64 | yes | in CI, for each change |
| macOS arm64 | yes | run by hand |
| Linux arm64 | yes | run by hand, with an older VM |
| macOS x64 | yes | not run |
| Windows x64, Windows arm64 | yes | not run |

On Windows, nothing was run. The archive has the format zip there, and Pharo
unpacks it. The library is looked for under the name `wasmtime.dll`.

## Errors

They are all subclasses of `WasmLibraryError`, and are signalled before any
function of Wasmtime is used.

| Error | Reason |
| --- | --- |
| `WasmLibraryNotFoundError` | There is no library. The message names the places. |
| `WasmWrongArchitectureError` | The library is for another system or processor than the VM. |
| `WasmWrongVersionError` | The library is another version of Wasmtime. The message names both. |

## Why one version

The program and the library share structures in memory. Their layout is not a
promise of Wasmtime and can change with each version. A wrong layout can end the
VM, or give wrong values without an error. So another version is refused.

`WasmHeaderCheck` compares each size, offset, number and signature that is written
in Pharo with the headers of Wasmtime. It writes a small program in C++ and compiles
it. [Development](development.md) says how to change the version.
