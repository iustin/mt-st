#!/bin/bash
#
# Verbose administrator tape workflow against a live mhvtl drive.
# Prints each command and its actual output so CI logs show real mt/stinit
# behavior (not just pass/fail summaries).
#
# Usage: workflow.sh <nst-dev>

set -euo pipefail

NST="$1"

run() {
	printf '\n$ %s\n' "$*"
	"$@"
}

WORK="$(mktemp -d -t mt-st-workflow.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

printf 'hello from archive 1\n' > "$WORK/file1.txt"
printf 'hello from archive 2\n' > "$WORK/file2.txt"

echo "================================================================"
echo "Verbose admin tape workflow on $NST"
echo "================================================================"

run ./stinit -v -f tests-integration/data/mhvtl.def "$NST"
run ./mt -f "$NST" status
run ./mt -f "$NST" stshowoptions
run ./mt -f "$NST" stinfo

# Write two tar archives (each close() writes a filemark) plus a trailing weofi
run ./mt -f "$NST" rewind
run tar -cf "$NST" -C "$WORK" file1.txt
run tar -cf "$NST" -C "$WORK" file2.txt
run ./mt -f "$NST" weofi 1

run ./mt -f "$NST" tell
run ./mt -f "$NST" rewind
run ./mt -f "$NST" status

# Space to the second archive, inspect position, and list its contents
run ./mt -f "$NST" fsf 1
run ./mt -f "$NST" status
run ./mt -f "$NST" tell
run tar -tf "$NST"
run ./mt -f "$NST" ststats

# Seek to end-of-data, then rewind and eject
run ./mt -f "$NST" eod
run ./mt -f "$NST" status
run ./mt -f "$NST" rewind
run ./mt -f "$NST" eject
run ./mt -f "$NST" status
