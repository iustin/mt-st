#!/bin/bash
#
# Run mt-st integration tests against a running mhvtl instance configured
# with tests-integration/mhvtl-conf/.
# Requires root, shelltest, mtx, lsscsi, tar, and built ./mt and ./stinit.

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
	echo "error: must run as root" >&2
	exit 1
fi

for bin in ./mt ./stinit shelltest mtx lsscsi tar sg_reset; do
	command -v "$bin" >/dev/null || { echo "error: missing $bin" >&2; exit 1; }
done

CHANGER="${CHANGER:-$(lsscsi -g | awk '/mediumx .*L700/ {print $NF; exit}')}"
[ -n "$CHANGER" ] || { echo "error: no STK L700 mediumx changer found" >&2; exit 1; }

DRIVE8_ST="${DRIVE8_ST:-$(lsscsi -g | awk '/tape .*ULT3580-TD8/ {print $(NF-1); exit}')}"
[ -n "$DRIVE8_ST" ] || { echo "error: no ULT3580-TD8 tape drive found" >&2; exit 1; }
DRIVE8_SG="${DRIVE8_SG:-$(lsscsi -g | awk '/tape .*ULT3580-TD8/ {print $NF; exit}')}"
[ -n "$DRIVE8_SG" ] || { echo "error: no sg device for ULT3580-TD8 found" >&2; exit 1; }
DRIVE8_NST="/dev/n$(basename "$DRIVE8_ST")"
DRIVE8_BASE="$(basename "$DRIVE8_NST")"
DRIVE8_NUM="${DRIVE8_ST#/dev/st}"
DRIVE8_MODE2="${DRIVE8_NST}l"
DRIVE8_MODE3="${DRIVE8_NST}m"

DRIVE10_ST="${DRIVE10_ST:-$(lsscsi -g | awk '/tape .*ULT3580-TDA/ {print $(NF-1); exit}')}"
[ -n "$DRIVE10_ST" ] || { echo "error: no ULT3580-TDA tape drive found" >&2; exit 1; }
DRIVE10_NST="/dev/n$(basename "$DRIVE10_ST")"

WORKDIR="$(mktemp -d -t mt-st-integ.XXXXXX)"
printf 'data for partition 0\n' > "$WORKDIR/part0.txt"
printf 'first file in partition 1\n' > "$WORKDIR/part1a.txt"
printf 'second file in partition 1\n' > "$WORKDIR/part1b.txt"
mknod -m 644 "$WORKDIR/st15" c 9 15

unload_dte_if_full() {
	local dte="$1" nst="$2"
	local line src
	line="$(mtx -f "$CHANGER" status 2>/dev/null | grep -E "Data Transfer Element ${dte}:Full" || true)"
	if [ -n "$line" ]; then
		src="$(echo "$line" | sed -nE 's/.*Storage Element ([0-9]+) Loaded.*/\1/p')"
		if ./mt -f "$nst" status 2>/dev/null | grep -q 'ONLINE'; then
			./mt -f "$nst" unlock 2>/dev/null || true
			./mt -f "$nst" eject 2>/dev/null || true
		fi
		if [ -n "$src" ]; then
			mtx -f "$CHANGER" unload "$src" "$dte" 2>/dev/null || true
		else
			mtx -f "$CHANGER" unload "" "$dte" 2>/dev/null || true
		fi
	fi
}

cleanup() {
	unload_dte_if_full 0 "$DRIVE8_NST"
	unload_dte_if_full 1 "$DRIVE10_NST"
	rm -rf "$WORKDIR"
}
trap cleanup EXIT

# Ensure both drives start empty so all slot numbers are visible in mtx status.
unload_dte_if_full 0 "$DRIVE8_NST"
unload_dte_if_full 1 "$DRIVE10_NST"

STATUS="$(mtx -f "$CHANGER" status)"
find_slot() {
	local tag="$1"
	echo "$STATUS" | sed -nE "s/.*Storage Element ([0-9]+):Full.*VolumeTag=${tag}.*/\1/p" | head -n 1
}

SLOT_L8="${SLOT_L8:-$(find_slot TST001L8)}"
SLOT_WP="${SLOT_WP:-$(find_slot TST002L8)}"
SLOT_LA="${SLOT_LA:-$(find_slot TST003LA)}"
SLOT_PA="${SLOT_PA:-$(find_slot TST004PA)}"

for var in SLOT_L8 SLOT_WP SLOT_LA SLOT_PA; do
	[ -n "${!var}" ] || { echo "error: could not find slot for $var in changer $CHANGER" >&2; echo "$STATUS" >&2; exit 1; }
done

echo "Using changer=$CHANGER"
echo "  DTE 0 (LTO-8):  $DRIVE8_ST ($DRIVE8_NST)  slots: rw=$SLOT_L8 wp=$SLOT_WP"
echo "  DTE 1 (LTO-10): $DRIVE10_ST ($DRIVE10_NST) slots: la=$SLOT_LA pa=$SLOT_PA"

# 1. Verbose admin tape workflow (skipped on sanitizer re-runs if SKIP_WORKFLOW=1)
if [ "${SKIP_WORKFLOW:-0}" != "1" ]; then
	tests-integration/mhvtl-tape.sh load "$CHANGER" "$SLOT_L8" 0 "$DRIVE8_NST"
	tests-integration/workflow.sh "$DRIVE8_NST"
	tests-integration/mhvtl-tape.sh unload "$CHANGER" "$SLOT_L8" 0 "$DRIVE8_NST"
fi

# 2. Automated shelltest assertions
echo ""
echo "================================================================"
echo "Running shelltest integration suite"
echo "================================================================"
tests-integration/mhvtl-tape.sh load "$CHANGER" "$SLOT_L8" 0 "$DRIVE8_NST"

shelltest -a -o 30 \
	"-DTAPE8_NOREW=$DRIVE8_NST" \
	"-DTAPE8_REW=$DRIVE8_ST" \
	"-DTAPE8_MODE2=$DRIVE8_MODE2" \
	"-DTAPE8_MODE3=$DRIVE8_MODE3" \
	"-DTAPE8_BASE=$DRIVE8_BASE" \
	"-DTAPE8_NUM=$DRIVE8_NUM" \
	"-DTAPE8_SG=$DRIVE8_SG" \
	"-DTAPE10_NOREW=$DRIVE10_NST" \
	"-DCHANGER=$CHANGER" \
	"-DSLOT_L8=$SLOT_L8" \
	"-DSLOT_WP=$SLOT_WP" \
	"-DSLOT_LA=$SLOT_LA" \
	"-DSLOT_PA=$SLOT_PA" \
	"-DWORKDIR=$WORKDIR" \
	tests-integration/mt-mhvtl.test
