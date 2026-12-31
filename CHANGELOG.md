# Changelog

## Changes in version 1.11 (Thu, 31 Dec 2026)

This is a large (for mt-st) release, adding new Linux `st` sysfs
inspection commands, `position_lost_in_reset` diagnostics,
immediate-mode filemark commands, LTO-10 density codes, several bug
fixes, and extensive documentation updates, while dropping legacy
Linux 2.x compatibility code. It is also the first release validated
end-to-end against the real Linux `st` kernel driver using the
[`mhvtl`](https://github.com/markh794/mhvtl) virtual tape library.

**Note on AI use:** this release has been prepared by Iustin Pop, with
the actual code writing handled by Gemini Neon (commits carry an
`Assisted-by: Google Gemini` trailer) and code reviews done by Claude
Opus.

### Significant & compatibility changes

**mt: the `we` and `weo` abbreviations for `weof` are now ambiguous.**
Adding the new `weofi` command means `we` and `weo` are no longer unique
abbreviations of `weof` and now fail with exit code 1 (`mt: ambiguous
command`), without touching the tape. Full `weof` and `eof` commands
work as before (`eo` was already ambiguous with `eod`). Scripts that
abbreviated `weof` as `we` or `weo` should be updated to use `weof`.

**stinit: legacy Linux 2.x compatibility code removed.** Support for
devfs (`/dev/tapes`) device discovery (removed in Linux 2.6.18) and the
Linux 2.4 `SCSI_IOCTL_SEND_COMMAND` INQUIRY fallback have been removed;
`stinit` now requires Linux >= 2.6 with `SG_IO` at runtime (in addition
to the Linux >= 3.4 kernel headers required to build since 1.10).

### New features

- mt: add `stinfo` and `ststats` commands (with `mt(1)` documentation
  and bash completion) to read Linux `st` sysfs attributes without
  opening the tape device:
  - `stinfo` (Linux >= 2.6.26) displays per-mode driver configuration
    and defaults (`defined`, enabled options, default block size,
    density, compression, and `position_lost_in_reset` on Linux >=
    6.15).
  - `ststats` (Linux >= 4.2) displays per-drive I/O counters, bytes
    transferred, I/O wait times, average read/write throughput,
    residuals, and in-flight I/O count.
- mt: detect the Linux `st` `position_lost_in_reset` sysfs attribute
  (Linux >= 6.15) in `status` and after failed tape commands, warning
  when the driver has blocked I/O following a device or bus reset until
  repositioned.
- mt: add `weofi` and `eofi` commands (using the `MTWEOFI` ioctl) to
  write filemarks in immediate mode without waiting for the drive buffer
  to flush, along with `mt(1)` documentation of their narrow use cases
  and bash completion support.
- mt: update the tape density table — add LTO-10 (`0x62`), LTO-10P
  (`0x63`, 40 TB Premium), StorageTek 9940A (`0x43`), and DLT VS160
  (`0x50`), and fix a typo in `0x0c` (`12960` to `12690` bpi).

### Bug fixes

- stinit: decode Linux 2.6+ extended SCSI tape minor numbers and raise
  the automatic scan limit from 32 drives to the kernel's 131,072-drive
  limit (`ST_MAX_TAPES`); previously, drives numbered 32 and higher
  could not be found by index and aliased to drives 0-31 when named by
  device file.
- mt: use `stat()` instead of opening the tape device in
  `stshowoptions`, and validate both `S_ISCHR()` and `SCSI_TAPE_MAJOR`.
  Previously, opening the device caused auto-rewind devices such as
  `/dev/st0` to rewind on close, switched the active driver mode when
  inspecting another mode (e.g. `/dev/nst0l`), failed with `EBUSY` while
  the drive was in use, misclassified block devices as character
  devices, and read whichever `st<N>` matched a non-tape character
  device's minor number.
- mt: NUL-terminate the sysfs read buffer and validate the parsed value
  in `stshowoptions`, fixing a potential stack buffer over-read or
  uninitialized read on malformed or empty sysfs input.
- mt: restrict post-failure device diagnostic hints (`offline`,
  `write-protected`, reset) to failed tape operations rather than
  argument-parsing errors, and make write-protection checks consistent
  across all write commands by enabling them for `eof`, `erase`, and
  `mkpartition` as well (on Linux `st`, `open()` usually already fails
  early with `EROFS` on a write-protected tape).
- mt(1): fix the reversed `partseek` argument order (partition first,
  block second).

### Minor changes

- Documentation: expand `erase` in `mt(1)` (starting position, partition
  scope, long vs. short erase, timeouts, servo tracks, WORM media, and
  Linux `st` / SCSI SSC references); document Linux 4.6+ `mkpartition`
  FDP and gigabyte unit-scaling behavior; note that `stwrthreshold`
  (`MT_ST_WRITE_THRESHOLD`) is a no-op since Linux 2.6; document
  compression algorithm selection (bits 8-15) for `defcompression` and
  `stinit(8)` `compression=`; update the `debug` option descriptions;
  and clean up stale Linux 2.x references (`drivers/scsi/README.st`,
  `/proc/scsi/scsi`) in `stinit(8)` and `README.md`.
- Tests/CI: add an `mhvtl`-based end-to-end integration test suite
  (`make integration-check`) and GitHub Actions job (with coverage and
  ASan/UBSan) exercising `mt` and `stinit` against real Linux `st`
  virtual LTO-8 and LTO-10 drives via TCMU.
- Internal: share Linux `st` minor-number definitions in `st_defs.h`
  (anyone customizing a non-default kernel `ST_NBR_MODE_BITS` now edits
  `st_defs.h`).

## Changes in version 1.10 (Fri, 18 Dec 2026)

This is a small release. mt and stinit now include `<linux/mtio.h>` from
the Linux kernel headers instead of the `mtio.h` copy previously shipped
with mt-st, which has been removed; the kernel headers were already
required, indirectly. On a current distribution the definitions used by
the programs are the same as before.

The vendored `mtio.h` file was added a very long time ago (in 2000,
version 0.6), when the Linux `st` driver was being actively developed
and adding new flags at a rapid pace (`MT_ST_NOWAIT`, `MT_ST_SET_CLN`,
`MT_ST_SILI`, etc.) while distros shipped much older
`/usr/include/linux/mtio.h` headers. The last functional addition to
`<linux/mtio.h>` was `MT_ST_NOWAIT_EOF` back in Linux 3.4 (2012).
Moreover, the vendored file already included other kernel headers itself
(`<linux/types.h>`, `<linux/ioctl.h>`), and stinit already includes
`<linux/major.h>`, so it was not a usable fallback when the kernel
headers were missing.

Building against kernel headers older than 3.4 will not work anymore,
since `MT_ST_NOWAIT_EOF` is used unconditionally.

Additionally, a few small improvements were made to the CI
configuration.

## Changes in version 1.9 (Sat, 14 Nov 2026)

This release is mostly about correctness: it fixes a large number of
bugs, many of them cases where mt or stinit silently did something
other than what was asked. mt now rejects invalid numeric arguments
instead of running the command with a different value; stinit has many
definition file parsing fixes, detects and reports failures of the
drive identification (the SCSI INQUIRY command), and no longer stops
initializing the drives at the first one that fails. Several memory
errors were also fixed, most of them found by running the tests under
the sanitizers, and the manual pages and bash completion received many
corrections.

Since many errors that used to go unnoticed are now reported, and some
settings are now applied differently, existing setups and scripts may
be affected: please read the significant changes below.

**Note on AI use:** a large part of the bugs fixed in this release were
found and fixed with the help of Claude, Anthropic's AI model. All the
changes credited to Iustin Pop below were made together with Claude,
starting from an AI-assisted review of the code, and were reviewed by
Iustin Pop; the corresponding commits carry a `Co-Authored-By: Claude`
line.

### Significant changes

**mt: numeric arguments are now strictly checked.** Previously,
invalid, empty or out of range numbers were silently converted to a
different value, and the command was then run with it and reported
success: for example `mt fsf abc` or `mt seek ""` used 0,
`mt fsf 5000000000` skipped 705032704 files (the number was truncated to
32 bits), `mt sttimeout abc` set the timeout to 0, `mt defblksize 64k`
set the default block size to 64 bytes, and `mt asf abc` rewound the
tape.

Such arguments are now rejected with an error and exit code 3, without
touching the tape or the driver settings. Valid numbers (including the
documented `-1` for the `def*` commands) work as before.

If you have seen unexplained tape positioning or driver settings in the
past, this might be the cause. Scripts that unknowingly relied on the
old behaviour (e.g. passing an empty variable) will now fail (Iustin
Pop).

**stinit: values directly before a closing brace are no longer
ignored.** A value placed directly before the closing brace of a
definition, as in `mode1 blocksize=0 compression=1}`, was silently
dropped: `stinit -p` reported an error, but a normal run simply didn't
apply that setting. Such values are now parsed correctly, so settings
that were previously ignored will now be applied to the drive. If your
`stinit.def` has definitions written this way, check that these settings
are what you want (Iustin Pop).

**stinit: failures of the SCSI INQUIRY command are now detected.** The
status of the INQUIRY command, used to identify the drive, is now
checked correctly; previously, a failed command was not detected, and
stinit went on using whatever data it got back. As a consequence, stinit
may now refuse to configure a drive whose INQUIRY command reports an
error; a recovered error (sense key RECOVERED ERROR) is not considered
a failure. The error message now shows the SCSI status and the sense data
reported by the drive; previously it showed an unrelated system error,
e.g. "No such file or directory" (Chris Dinneen and Iustin Pop).

These checks could only be tested with the Linux `scsi_debug` emulated
tape drive, not with real drives. If stinit no longer configures a drive
that worked with the previous version, please report it at
<https://github.com/iustin/mt-st/issues>, including the error message
printed by stinit: it now shows the status and sense data reported by
the drive, which should be enough to find out what went wrong.

**stinit: without arguments, all drives are now initialized even if one
of them fails.** Previously, stinit run without drive arguments stopped
at the first drive it couldn't initialize, for any reason (no matching
definition, a failed INQUIRY, a setting the driver refused, or the
drive being in use), silently skipped all the following drives, and
still exited with status 0. It now goes on with the next drive, reports
how many drives failed, and exits with status 1 if any of them failed;
as documented, it still stops at the first tape number that doesn't
exist. Errors opening a drive (e.g. because it is in use) are now also
reported. If you run stinit without arguments from a boot script or
service, note that a drive without a matching definition now makes it
exit with an error (Iustin Pop).

**stinit: definition blocks without modes are ignored, and always have
been.** Previous versions of the manual page and of the example file
incorrectly said that a block without any `modeN` keyword (and with no
identification keywords) can be used to define common parameters for
all devices. If your `stinit.def` relies on this, those parameters have
never been applied; move them into each device block, before the first
`modeN` keyword. The manual page and the example file now describe the
actual behaviour (Iustin Pop).

### Bug fixes

- stinit: many fixes in the definition file parsing: a final `}` was
  lost when the last line of the file didn't end with a newline, lines
  longer than 254 characters were misparsed (they are now reported as
  errors), a too long definition overflowed a stack buffer (now also
  reported as an error; as the definition file is installed by root, the
  impact should be minimal), and a stray `mo` at the end of a maximum
  size definition made the parser read past the end of a buffer (now
  reported as an illegal mode) (Iustin Pop).
- stinit: fix three memory errors outside the definition parsing: the
  error message for a failed SCSI INQUIRY could overflow a stack buffer
  when the device name was very long, the "No modes in definition"
  warning printed uninitialized memory when the definition file was
  empty, and a short reply to the INQUIRY command left part of the drive
  identification filled with random data (Iustin Pop).
- Stricter argument checking: both mt and stinit now only accept the
  exact `--version` option (previously, any option starting with `--v`,
  e.g. `--verbose`, printed the version), and `mt stshowoptions` now
  rejects arguments, which were previously silently ignored (Chris
  Dinneen, and Iustin Pop for stinit).
- mt: remove the undocumented `cleaning` option of `stoptions`,
  `stsetoptions` and `stclearoptions`, which sent invalid values to the
  driver and always failed; use `stsetcln` instead (Chris Dinneen).

### Minor changes

- Documentation fixes: describe the quick (non-secure) erase via
  `erase 0`, fix the stinit `fast-eod` keyword name and other errors in
  the manual pages, and use `fast-eod` instead of the older `fast-mteom`
  spelling in the example file (both are accepted by stinit) (Chris
  Dinneen).
- Bash completion improvements: complete the same keywords for
  `stoptions`, `stsetoptions` and `stclearoptions`, allow completing
  several of them, only match keywords from their beginning, and
  complete the missing `-t` and `--version` options (Chris Dinneen).
- mt: use a bounded write when building the sysfs path in
  `stshowoptions` (hardening, Chris Dinneen).
- Development: document the definition file parsing code, make UBSan
  findings fail the CI sanitizers job, add a `make san-check` target
  to run the sanitizer tests locally, and make the mt tests independent
  of the system's default tape device (Iustin Pop).

Thanks Chris for the many fixes and cleanups!

## Changes in version 1.8 (Sat, 08 Feb 2025)

After almost two years, a number of minor fixes and improvements have accumulated:

- A number of density code updates: LTO-9, 9track Reels, IBM 3480 and 3490E
  (from Chris Dinneen) and IBM 3592 (Kai Mäkisara)
- Fix write protect reporting (Kai Mäkisara)
- Implement support for the `MT_ST_NOWAIT_EOF` flag, via the new `weof-no-wait`
  for stinit (Kai Mäkisara)
- While at it, correctly report errors if some options cannot be set, rather
  than pretending all is good (also Kai Mäkisara)
- Improve the bash completion code to handle option completion better (Chris
  Dinneen)
- Very minor build system improvements and coverage extension (Iustin Pop)

Thanks Kai and Chris for the many improvements!

## Changes in version 1.7 (Thu, 20 Apr 2023)

Fixes a single bug in stinit parsing of invalid definitions. This is a
trivial bug, and only affects config files manually installed by root,
so the impact should be minimal.

The bug also does not appear on amd64/x86, but (in Debian) was only
triggered (as undefined behaviour) on mips64el, arm64 and s390x,
likely due to different platform behaviour.

## Changes in version 1.6 (Wed, 19 Apr 2023)

This is bugfix release agains 1.5. In between 1.4 and 1.5, the "make
check" target was migrated to using
[shelltest](https://github.com/simonmichael/shelltestrunner), but the
`make dist` and `distcheck` targets were no, so the built archive was
actually not. This only fixes that and has no functional code changes
from 1.5.

## Changes in version 1.5 (Wed, 19 Apr 2023)

Trivial release:

- add IBM 3590 B/E format to tape densities table (Chris Dinneen).

Thanks!

## Changes in version 1.4 (Sun, 30 Aug 2020)

Small bugfixes and improvements release:

- show default tape device in usage output (Iustin Pop).
- improve parsing of the stinit.def configuration file to detect and
  flag some of the possible errors, and add tests to prevent
  regressions (Iustin Pop).
- add LTO-8 (hrchu) and LTO-7 formatted as M8 (Iustin Pop) density
  codes.
- internal code improvements for issues flagged by Coverity scan
  warnings (Gris Ge).
- add bash auto-completion file (Paweł Marciniak).
- don't strip anymore binaries on installation, as nowadays this is
  the job of package managers (Dan Horák).

Thanks to all the contributors!

## Changes in version 1.3 (Sun, 01 May 2016)

Small bugfixes and improvements:

- add more density codes (Kai Mäkisara)
- check for overflow when using k, M or G suffixes (Kai Mäkisara)
- allow negative argument for mkpartition, supported by Linux 4.6 and
  later (Kai Mäkisara)
- fix compilation with musl libc (Felix Janda)
- allow configuring the tape device and installation paths (e.g. /bin
  vs. /usr/bin) at build/install time (Iustin Pop)
- code cleanups from the SUSE package (Alexey Svistunov)
- update the supplied example file (Alexey Svistunov)
- fix config file parsing bug in stinit (Iustin Pop)

## Changes in version 1.2 (Sun, 07 Feb 2016)

This a mostly a cleanup release after many years of no updates,
integrating pending fixes and distribution patches from Debian and
RedHat, and a change of maintainership:

- many updates to density codes (SDLT, LTO 5,6 and 7, etc.) (various
  people)
- multiple man page updates (various people)
- improve default tape device handling in `mt`: check that it actually
  is a character device, in order to show better error messages when
  `/dev/tape` is a different type (e.g. directory when using `udev`)
- small bug fix in stinit in parsing the input file (David Binderman)
- improve build system by allowing easier customisation of build flags
  and installation directory (via `DESTDIR`, not prefix) and by
  sanitising the creation of the dist archive (Iustin Pop)
- sanitise the source code to get rid of GCC warnings (Jan Christoph
  Nordholz, Iustin Pop)
- add `stshowoptions` alias to `stshowopt` (Ivo De Decker)
- expand the provided `stinit.def.examples` file (Suggested by
  Ralf-Peter Rohbeck)
- improve the `--help` output of stinit (Dan Horák)
- change of maintainership to Iustin Pop <iustin@k1024.org>

## Changes in version 1.1 (Sun, 27 Apr 2008)

- unused defines removed from `mtio.h` (compiles also with
  distributions not having `linux/qic117.h`)
- add support for `MT_ST_SILI` to mt and stinit
- add mt command `showoptions` for kernels >= 2.6.26
- fix mode number printing in stinit's verbose mode (from Martin Jacobs)

## Changes in version 0.9b (Sun, 21 Aug 2005)

- stinit: fix back out to `SCSI_IOCTL_SEND_COMMAND` for 2.4 kernels
  (2.4 uses errno `EINVAL` for unsupported ioctls)

## Changes in version 0.9 (Sun, 29 May 2005)

- mt: more density codes
- stinit: try first `SG_IO` for inquiry, if the ioctl fails, try
  `SCSI_IOCTL_SEND_COMMAND`; note that error checking for `SG_IO` is
  very simplistic for now

## Changes in version 0.8 (Tue, 13 Apr 2004)

- put man pages into `/usr/share/man/man1`, respectively
  `/usr/share/man/man8`
- in devfs, `/dev/tapes/tape<n>` does not match *n*th drive after
  rmmoding and insmodding the st driver; fix provided by Philippe
  Troin
- documentation cleanup
- add some density translations
- counts can use the `k`, `M`, or `G` postfix

## Changes in version 0.7 (Wed, 21 Nov 2001)

mt:

- add command `eject` for compatibility with GNU mt (synonym for
  `offline` and `rewoffl`)
- the `load` and `erase` commands accept an argument
- add `CLN` (cleaning request) to status
- add command `stsetcln` to set the cleaning request recognition options
- add the flag `no-wait` to the settable/clearable options
- some new density codes added

stinit:

- the directory scanning for tape devices is restricted to files with
  certain names in some directories to avoid triggering automatic
  module loading for device that don't exist (original patch from
  Philippe Troin)
- support for `devfs` (`/dev/tapes`) added
- logging bug fixes
- add setting the cleaning request parameter
- add setting the no-wait (immediate) bit

## Changes in version 0.6 (Thu, 30 Nov 2000)

mt:

- uses local `mtio.h` to include support for the most recent driver
  features even when compiled on a system having old `mtio.h`
- on-line and write-protect are checked after some errors and a
  message is printed if the probable error reason is found
- the tape is opened with flag `O_NONBLOCK` for commands that are
  useful even when the device is not ready (no tape)
- some new density codes added for printout
- OnStream drives using the `osst` driver recognised
- the obsolete command 'datcompression' is removed
- new option `--version`

stinit:

- fix the bug with whitespace at the beginning of lines in the
  configuration file
- use `O_NONBLOCK` to open the tape (anticipate kernel change)

## Changes in version 0.5b (Sun, 16 Aug 1998)

mt:

- corrected the bug that caused the command argument to be ignored if
  option `-f` was used
- density `0x45` (TR-4) added to known density list

stinit:

- added `#include <errno.h>` to enable compilation with glibc

## Changes in version 0.5

- utility stinit added to package
- GNU Public License used for both programs
- binaries not distributed any more

mt:

- command `asf` added
- command `datcompression` not compiled in default configuration
- support added for setting timeouts
- bugs in argument parsing corrected
- help prints all commands
- some code cleanup

## Changes in version 0.4

- support for the ioctls for partitioned tapes
- compiles also with 1.2.13
- the driver options can be specified also with keywords
- floppy tape type is shown
- (not working) support for other operating systems removed

## Changes in version 0.3

- support for new ioctls
- accepts hexadecimal numbers with prefix `0x`
- the datcompression command improved (although it is being overridden
  by the command compression using a new ioctl)
- bus fixes
