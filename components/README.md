# Components

Four components, made for this project, with the sources that they are built from:

| File | Written in | What it is |
| --- | --- | --- |
| `markdown.wasm` | Rust | from Markdown to HTML, and the headings and links of a text. It uses [pulldown-cmark](https://github.com/pulldown-cmark/pulldown-cmark) |
| `qr-code.wasm` | C | from a text to a QR code. It uses [qrcodegen](https://github.com/nayuki/QR-Code-generator) |
| `probe.wasm` | Rust | a program that tries each thing that WASI 0.2 can give. The tests use it |
| `printer.wasm` | Rust | prints the values that it gets, of each type of WIT. The tests use it, to compare Pharo with another host |

The first two need nothing of the system. [Real programs](../docs/published-modules.md)
says how to use them from Pharo.

## Build them

```bash
scripts/build_components.sh
```

It needs Docker. All tools have a fixed version, so the same sources give the same bytes:
`scripts/build_components.sh --check` builds them again and compares.
The Rust compiler gives other bytes on another processor. The files here were made on arm64,
so compare them on arm64.

## Licences

The sources here have the licence of this project, MIT. The compiled files also hold code
of others, under licences that allow it: [LICENSES.md](LICENSES.md) names each one.
