#!/bin/sh
# Builds at the lowest priority with four Lean threads.
cd "$(dirname "$0")"
exec nice -n 19 env LEAN_NUM_THREADS=4 lake build "$@"
