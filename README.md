# mt-st tools

This directory contains two programs, `mt` and `stinit`, for
Linux-specific magnetic tape drive handling.

The project was authored and is copyright by Kai Mäkisara
(<Kai.Makisara@kolumbus.fi>), and since version 1.2 is maintained by
Iustin Pop (<iustin@k1024.org>). For copyright information, see the
`COPYING` file.

For more information, bug reports and the source code repository,
please see the project homepage at <https://github.com/iustin/mt-st>.

[![GitHub Workflow Status](https://img.shields.io/github/actions/workflow/status/iustin/mt-st/ci.yml?branch=main)](https://github.com/iustin/mt-st/actions/workflows/ci.yml)
[![Codecov](https://img.shields.io/codecov/c/github/iustin/mt-st)](https://codecov.io/gh/iustin/mt-st)
![Debian package](https://img.shields.io/debian/v/mt-st/sid)
![Ubuntu package](https://img.shields.io/ubuntu/v/mt-st)
![GitHub Release Date](https://img.shields.io/github/release-date/iustin/mt-st)
![GitHub commits since latest release](https://img.shields.io/github/commits-since/iustin/mt-st/latest)

## mt

`mt` is a standard `mt` with additional commands for the Linux SCSI
tape (`st`) driver, including Linux-specific ioctls and sysfs
inspection (`stshowoptions`, `stinfo`, `ststats`). Although tailored
for SCSI tapes, it can also be used with other Linux tape drivers
supporting the same ioctls (some commands may not work with all
drivers). See `mt.1` for the full list of commands and options.

## stinit

The program `stinit` is meant for initializing SCSI tape drive modes at
system startup, when the tape driver module is loaded, or when new tape
drives are added using:

    echo "y z v" > /sys/class/scsi_host/hostx/scan

where `x`=host, `y`=channel, `z`=id, `v`=lun (`-` is a wildcard).

The parameters used in initialization of a tape drive are fetched from
a text file. The parameter file is indexed by the inquiry data
returned by the drive, i.e., the parameters are defined by the drive
manufacturer, model, etc. This means that the initialization for a
drive does not depend on its hardware address. A similar method is
used by most Unices either within the kernel or outside the kernel.

The contents of the configuration file and the command line parameters
are defined in the man page `stinit.8`. A sample configuration file
`stinit.def.examples` is included in this distribution. It can be used
as an example when writing descriptions for the tape drives in a
system. NOTE that the examples by no means specify what are the
"correct" parameters for different types of devices.

Both `mt` and `stinit` are configured for the default Linux `st` driver
layout of 4 modes (`ST_NBR_MODE_BITS` = 2) and up to 131,072 tape
drives using Linux 2.6+ extended minor numbers. If the kernel is
configured for a different number of tape modes (`ST_NBR_MODE_BITS` in
`drivers/scsi/st.h`), adjust `ST_NBR_MODE_BITS` in `st_defs.h`
accordingly.

## Contents

The files and directories:

- `README.md`: this file
- `CHANGELOG.md`: changes between versions
- `COPYING`: the GNU General Public License
- `Makefile`: build, test, and install rules
- `mt.c`: `mt` source
- `mt.1`: `mt(1)` man page
- `st_defs.h`: shared Linux SCSI tape minor-number definitions
- `stinit.c`: `stinit` source
- `stinit.8`: `stinit(8)` man page
- `stinit.def.examples`: example configurations for different devices
- `mt-st.bash_completion`: bash completion file for `mt`
- `tests/`: unit and CLI test suite (`shelltestrunner`)
- `tests-integration/`: `mhvtl`-based end-to-end integration test suite

## Building, testing, and installation

Building requires Linux kernel headers >= 3.4 (which provide
`<linux/mtio.h>` and `<linux/major.h>`):

- review `Makefile` (paths, `DEFTAPE`, build flags)
- `make`
- `make check` (optional; runs the unprivileged test suite, requires
  `shelltestrunner`)
- `make install`

For running the sanitizer suite (`make san-check`, requires `clang`) or
the root/kernel `mhvtl` integration tests (`make integration-check`),
see `Makefile` and [tests-integration/README.md](tests-integration/README.md).
