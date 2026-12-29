#!/bin/bash
#
# Helper: load or unload a virtual cartridge and wait until the drive settles.
# Usage:
#   mhvtl-tape.sh load   <changer> <slot> <dte> <nst-dev>
#   mhvtl-tape.sh unload <changer> <slot> <dte> <nst-dev>

set -euo pipefail

ACTION="$1"
CHANGER="$2"
SLOT="$3"
DTE="$4"
NST="$5"

case "$ACTION" in
load)
	mtx -f "$CHANGER" load "$SLOT" "$DTE"
	for _ in $(seq 1 50); do
		if ./mt -f "$NST" status 2>/dev/null | grep -q 'ONLINE'; then
			exit 0
		fi
		sleep 0.2
	done
	echo "error: $NST did not come ONLINE after loading slot $SLOT into DTE $DTE" >&2
	./mt -f "$NST" status >&2 || true
	exit 1
	;;
unload)
	if ./mt -f "$NST" status 2>/dev/null | grep -q 'ONLINE'; then
		./mt -f "$NST" eject 2>/dev/null || true
	fi
	mtx -f "$CHANGER" unload "$SLOT" "$DTE"
	;;
*)
	echo "usage: $0 load|unload <changer> <slot> <dte> <nst-dev>" >&2
	exit 2
	;;
esac
