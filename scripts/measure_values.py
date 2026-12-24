#!/usr/bin/env python3
"""Say what the calls of WasmBenchmark>>#measureValues cost from Python.

    scripts/measure_values.py <component>

It needs the package 'wasmtime' of PyPI. The component is that of WasmBenchmark. In an
image with the group 'Development' of the baseline, this writes it:

    'values.wat' asFileReference writeStreamDo: [ :stream |
        stream << WasmBenchmark new valueComponentText ]

Each number is the median of seven rounds, as in WasmBenchmark.
"""

import statistics
import sys
import time

import wasmtime
from wasmtime import component

if len(sys.argv) != 2:
    sys.exit(f"usage: {sys.argv[0]} <component>")

engine = wasmtime.Engine()
store = wasmtime.Store(engine)
with open(sys.argv[1], encoding="utf-8") as file:
    code = component.Component(engine, wasmtime.wat2wasm(file.read()))
instance = component.Linker(engine).instantiate(store, code)


def measure(title, times, name, *arguments):
    function = instance.get_func(store, name)
    rounds = []
    for _ in range(8):
        start = time.perf_counter()
        for _ in range(times):
            function(store, *arguments)
        rounds.append((time.perf_counter() - start) / times * 1e6)
    print(f"| {title} | {statistics.median(rounds[1:]):.1f} microseconds |")


numbers = list(range(1, 100_001))
text = "Hello from Pharo"
assert instance.get_func(store, "echo-text")(store, text) == text
assert instance.get_func(store, "echo-numbers")(store, numbers) == numbers

print("| What | Time |")
print("| --- | ---: |")
measure("A component adds two numbers", 10_000, "add", 40, 2)
measure("A component gives a short text back", 1_000, "echo-text", text)
measure("A component gives a list of 100,000 numbers back", 1, "echo-numbers", numbers)
