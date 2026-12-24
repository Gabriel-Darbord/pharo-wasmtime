# Signals and the VM

One setting of Wasmtime decides whether the image lives. This project always sets
it, and does not let you change it.

## The setting

Compiled code must notice when a module reads outside its memory. Wasmtime has two
ways:

1. **With signals.** The code does not check. The memory is surrounded by pages
   that nobody may read. The processor signals the mistake to the operating system,
   and Wasmtime catches this signal. This is the default of Wasmtime.
2. **With checks.** The code compares each address with the size of the memory, and
   calls Wasmtime when it is outside.

`WasmConfiguration` always chooses the second way, with
`wasmtime_config_signals_based_traps_set(config, false)`. It does the same for the
division by zero and other traps.

## What happens otherwise

The VM of Pharo catches the same signals, to write a report when it crashes. Two
programs in one process that both catch them must agree. On macOS they do not
always:

- Wasmtime asks the system for these signals with a "Mach port", one time for each
  thread, at the first call into a module.
- It does so only if an engine with signals exists at that moment.
- If the first engine in the image was one with checks, the thread of Pharo never
  gets its port. When a later engine with signals makes a mistake in this thread,
  the signal goes to the VM. The VM takes it for a crash of its own, and ends.

So the result depends on what was done before in the same image, also by another
project. This can be read in the source of Wasmtime 52.0.1, in `traphandlers.rs`,
where `lazy_per_thread_init` is called, and in `machports.rs`.

On Linux the engine with signals did not end the VM in our tries. It stays off
there too: a setting that is safe must not depend on the system.

## The test

`WasmSurvivalCheck` traps in every way that the WebAssembly test suite has.
`WasmSurvivalTest` runs it in a second VM, on the same image:

- with the setting of this project, each trap comes back with its code
- on macOS, with signals, the second VM ends. This test shows that the first one
  would notice a mistake.

Only run `WasmSurvivalCheck new runWithSignals` in an image that you can lose.

## What it costs

The checks themselves cost almost nothing in our measures. What costs time are the
limits, which are another setting: the code counts its instructions, so that it can
be stopped. [Speed](speed.md) has the numbers, and `scripts/measure_settings.sh`
measures them again.

## Threads

A second rule comes from the VM. C can call Pharo only from the thread that runs
Pharo. Wasmtime writes the outputs of a WASI program from other threads. So this
project does these functions in Pharo, and never gives Wasmtime a callback for them.
The outputs of a component with WASI 0.2 go through a file for the same reason: Wasmtime
writes it, and Pharo reads it.

## Processes

A third rule comes from the VM as well. When C calls Pharo, the process that called C
only waits, and any other process can end it or signal an exception in it: a
timeout, for example. It would then go on in Pharo while C is not done, and the VM
would crash.

A function of Pharo that a component calls has the same rule. It runs in your process,
between two slices, and not inside the call of C.

So no process of yours ever calls such code. A process of this project does it, a
`WasmWorker`, which nobody else knows. Yours waits for it, and can be interrupted
while it waits. It leaves the call when C is done with its slice, some milliseconds
later.

The `WasmWorker` has a queue of tasks, one for each process that waits for it. A
process that is suspended in a call holds nothing that the others need, but its own
store.

Do not end the process with the name `Wasmtime`.
