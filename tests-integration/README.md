# mhvtl Integration Tests

This directory contains end-to-end integration tests that exercise `mt` and
`stinit` against real Linux `st` tape devices backed by
[mhvtl](https://github.com/markh794/mhvtl) (a virtual SCSI tape library).

Unlike `make check` (which runs fast, unprivileged CLI/parser tests in
`tests/`), these tests require root privileges and Linux kernel modules
(`st`, `target_core_user`, and `tcm_loop`).

## Files

- `mhvtl-conf/device.conf`, `mhvtl-conf/library_contents.10`: minimal
  single-library configuration (STK L700 changer, one IBM ULT3580-TD8
  LTO-8 drive, one IBM ULT3580-TDA LTO-10 drive, and four virtual
  cartridges: writable LTO-8, write-protected LTO-8, LTO-10, and LTO-10P).
- `data/mhvtl.def`: `stinit` definitions matching the two virtual drives.
- `workflow.sh`: verbose administrator workflow printing actual `stinit`,
  `mt`, and `tar` commands and their outputs.
- `mt-mhvtl.test`: `shelltest` assertion suite covering LTO-8/LTO-10
  status, sysfs options (`stshowoptions`, `stinfo`, `ststats`), `stinit`
  (multiple modes and invocation forms), driver parameters, medium
  `lock`/`unlock`, exact positioning in both variable and fixed block
  modes, partitioning (`mkpartition`, `setpartition`, `partseek`), SCSI
  device reset (`position_lost_in_reset`), `weof`/`weofi`, `erase`,
  `eject`/`DR_OPEN`, and write-protection (`WR_PROT`/`EROFS`).
- `run-mhvtl.sh`: orchestrator invoked by `make integration-check`.
- `mhvtl-tape.sh`: helper for loading and unloading virtual cartridges.

## Running locally

The steps below use `mhvtl`'s in-tree TCMU backend (`target_core_user` +
`tcm_loop`), which avoids building an out-of-tree kernel module or needing
kernel headers. See `.github/workflows/ci.yml` for the pinned `MHVTL_REF`.

1. Install dependencies (Debian/Ubuntu):

   ```sh
   sudo apt-get install -y \
     zlib1g-dev libudev-dev pkg-config liblz4-dev libzstd-dev \
     libtcmu2 sg3-utils lsscsi mtx shelltestrunner
   # If your cloud/minimal kernel splits st.ko out:
   modinfo st || sudo apt-get install -y "linux-modules-extra-$(uname -r)"
   sudo modprobe -a st target_core_user tcm_loop
   ```

2. Build, install, and start `mhvtl` with the test library config:

   ```sh
   MHVTL_DIR="$(mktemp -d)"
   git clone https://github.com/markh794/mhvtl.git "$MHVTL_DIR"
   git -C "$MHVTL_DIR" checkout <MHVTL_REF>
   make -C "$MHVTL_DIR" TCMU=1
   sudo make -C "$MHVTL_DIR" TCMU=1 install-user
   rm -rf "$MHVTL_DIR"
   sudo systemd-tmpfiles --create || true
   sudo install -m 644 tests-integration/mhvtl-conf/device.conf /etc/mhvtl/device.conf
   sudo install -m 644 tests-integration/mhvtl-conf/library_contents.10 /etc/mhvtl/library_contents.10
   sudo rm -f /etc/mhvtl/library_contents.30
   sudo sed -i '/^MHVTL_BACKEND=/d;/^CAPACITY=/d' /etc/mhvtl/mhvtl.conf
   printf 'MHVTL_BACKEND=tcmu\nCAPACITY=10\n' | sudo tee -a /etc/mhvtl/mhvtl.conf
   sudo make_vtl_media --create-dir --force
   sudo edit_tape -l 10 -m TST002L8 -w on
   sudo systemctl daemon-reload
   sudo systemctl start mhvtl.target
   ```

3. Build `mt-st` and run the suite:

   ```sh
   make
   sudo make integration-check
   # Pass SKIP_WORKFLOW=1 to run only the shelltest assertions:
   sudo SKIP_WORKFLOW=1 make integration-check
   ```

4. Stop the virtual library when done:

   ```sh
   sudo systemctl stop mhvtl.target
   ```
