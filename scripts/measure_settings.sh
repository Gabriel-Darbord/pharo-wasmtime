#!/usr/bin/env bash
# Say what the settings of this library cost in time.
#
#   scripts/measure_settings.sh <wasmtime>
#
# <wasmtime> is the command 'wasmtime', of the version that this library needs.
# The first setting finds traps with the signals of the processor. It must not run
# inside the VM of Pharo, so this script measures with the command.
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: $0 <wasmtime>" >&2
  exit 2
fi

wasmtime=$1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Calls alone, then loops that read and write a memory.
cat > "$work/work.wat" <<'WAT'
(module
  (memory 160)
  (func $fibonacci (param $n i32) (result i32)
    (if (result i32) (i32.lt_u (local.get $n) (i32.const 2))
      (then (local.get $n))
      (else (i32.add
        (call $fibonacci (i32.sub (local.get $n) (i32.const 1)))
        (call $fibonacci (i32.sub (local.get $n) (i32.const 2)))))))
  (func (export "calls") (drop (call $fibonacci (i32.const 42))))
  (func $sieve (param $limit i32)
    (local $number i32) (local $multiple i32)
    (memory.fill (i32.const 0) (i32.const 1) (local.get $limit))
    (local.set $number (i32.const 2))
    (loop $next
      (if (i32.load8_u (local.get $number)) (then
        (local.set $multiple (i32.mul (local.get $number) (local.get $number)))
        (block $marked (loop $mark
          (br_if $marked (i32.ge_u (local.get $multiple) (local.get $limit)))
          (i32.store8 (local.get $multiple) (i32.const 0))
          (local.set $multiple (i32.add (local.get $multiple) (local.get $number)))
          (br $mark)))))
      (local.set $number (i32.add (local.get $number) (i32.const 1)))
      (br_if $next (i32.lt_u (local.get $number) (i32.const 3163)))))
  (func (export "memory") (local $round i32)
    (loop $again
      (call $sieve (i32.const 10000000))
      (local.set $round (i32.add (local.get $round) (i32.const 1)))
      (br_if $again (i32.lt_u (local.get $round) (i32.const 60))))))
WAT

# The shortest of five runs, in seconds.
measure() {
  local function=$1
  shift
  for _ in 1 2 3 4 5; do
    TIMEFORMAT=%R
    { time "$wasmtime" run -C cache=n "$@" --invoke "$function" "$work/work.wat" >/dev/null 2>&1; } 2>&1
  done | sort -n | head -1
}

echo "| Settings | Calls | Loops over a memory |"
echo "| --- | ---: | ---: |"
row() {
  local title=$1
  shift
  echo "| $title | $(measure calls "$@") s | $(measure memory "$@") s |"
}
row "Traps found with signals, no limits (not possible in Pharo)" -O signals-based-traps=y
row "Traps found by the code, no limits (\`isMetered: false\`)" -O signals-based-traps=n
row "Traps found by the code, with limits (the default here)" -O signals-based-traps=n -W fuel=18446744073709551615
