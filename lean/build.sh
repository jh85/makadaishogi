#!/bin/sh
# Builds at the lowest priority with two Lean threads, in a systemd user
# scope capped at MAKA_MEM (default 30G, no swap): a kernel check that runs
# away is killed alone instead of the whole machine running out of memory.
# The scope's peak memory is printed at the end.
cd "$(dirname "$0")"
exec systemd-run --user --wait --collect --pipe -q \
  -p MemoryMax="${MAKA_MEM:-30G}" -p MemorySwapMax=0 -p Nice=19 \
  -p WorkingDirectory="$PWD" --setenv=PATH="$PATH" \
  --setenv=LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-2}" \
  lake build "$@"
