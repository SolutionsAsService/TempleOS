# Backend: HolyC games on TempleOS

TempleOS holds the only HolyC compiler and the runtime these games need. This backend makes it a build target
instead of a place you type into.

```
 game repo (HolyC + shadw.json)
        │  node Backend/tools/gamec.mjs check     host rules: manifest, lint, include graph, 8.3 names
        ▼
   staged tree ── Backend/Lib (shared runtime) + game files
        │  gamec build                            FAT32 hard-disk image (mkfs.fat + mcopy)
        ▼
   game disk ──► TempleOS live CD in QEMU (V5.03 ISO, supplied by you)
                      │  typed through the QEMU monitor: MountIDEAuto;  #include "C:/AUTOTEST"
                      │  AUTOTEST.HC: the disk becomes boot drive and home, compile + tests inside ExePutS
                      ▼
          COM1 ──► serial.log   BACKEND_OK / BACKEND_FAIL + the whole terminal text   ──► gamec exit code
```

## State, stated plainly

| Part | State |
|---|---|
| `gamec check` | works; ThirdTemple 61 files PASS (adds: lone `$`, `continue`) |
| `gamec build` | works; a 64 MB MBR + FAT32 image that TempleOS V5.03 mounts as `C:` (2026-11-10) |
| `gamec run` | **works** (2026-11-10, TempleOS V5.03 live CD, QEMU 8.2 TCG, no KVM): boot to verdict in about 70 s; ThirdTemple's `Load.HC` compiles in about 45 s and `Tests/Auto` passes (T3 FILE, T4 MEM, TWORLD) |
| `gamec dist` | **works** (2026-11-10): installs TempleOS V5.03 from the ISO with its own installer (cached), adds the game, an auto-start `~/Once.HC` and a no-menu MBR; `run.sh`, `run.bat`, README, zip. ThirdTemple's bundle boots to its title in about 60 s (TCG) with nothing typed |
| `gamec play` | **works**: boots a bundle with its own `run.sh` headless and drives a play script; ThirdTemple's `tools/dist_test.play` proves title, save, power-off, continue, quit to the shell |
| `Lib/Host.HC` (serial log) | compiled and run by TempleOS: `HostLog`, `HostDone`, `HostDocDump` reach `serial.log` |

Why a hard disk and not a CD: V5.03 reads files only from RedSea and FAT32 (`FSt_ISO9660` is "Not Supported";
`Kernel/BlkDev/DskFile.HC` dispatches only those two), so an ISO9660 data disc mounts but cannot be read.

Nothing here is marked verified until a TempleOS run says so (`FORK.md`, rule 3).

## What a game provides

A `shadw.json` with `id`, `title`, `version`, `language: "HolyC"`, `runtime`, `entry`, `load`, `install_path`, and
optionally `tests.templeos`, the line that runs its tests inside TempleOS. `Load.HC` compiles everything and runs
nothing; `Run.HC` loads and launches. ThirdTemple is the reference.

## Using it

```
node Backend/tools/gamec.mjs check ../ThirdTemple
node Backend/tools/gamec.mjs build ../ThirdTemple out/temple.img
node Backend/tools/gamec.mjs run   ../ThirdTemple out/temple.img --tos TempleOS.ISO --out out --shots out/shots
#   compile only:  --exec '#include "::/Home/HolyTemple/Load"'
#   tests + a driven tour with screenshots:
#   --exec '#include "::/Home/HolyTemple/Tests/Auto";#include "::/Home/HolyTemple/Tests/TShots"' --counter tt_fails \
#   --play ../ThirdTemple/tools/shots.play
```

`gamec run` never writes into the game directory, so it works on a read-only copy. Without `[out.img]` the image goes
next to the game dir (`<game>/../<id>.img`) and the serial log next to the image. When `$SHADW_ARTIFACT_DIR` is set
(the SHADW Game Suite's `shadw game test`, which runs it under SHADW Forge with network off) the serial log and
screenshots default to `$SHADW_ARTIFACT_DIR`, where Forge hashes them, and the image and its staging to the temp dir
(the image is at least 64 MB, Forge's whole artifact budget); an explicit `[out.img]` or `--out` still wins. QEMU runs
with `-nic none`: nothing in a test run uses the network.

### Release bundles: `gamec dist` and `gamec play`

```
node Backend/tools/gamec.mjs dist ../ThirdTemple ../ThirdTemple/dist --tos TempleOS.ISO \
     --readme ../ThirdTemple/tools/make_dist.README.txt --notice ../ThirdTemple/NOTICE
node Backend/tools/gamec.mjs play ../ThirdTemple ../ThirdTemple/dist/HolyTemple-0.2.0 --script ../ThirdTemple/tools/dist_test.play --shots out/shots
```

`dist` writes `<dist>/<Name>-<version>/` and `<Name>-<version>.zip`:
- `<Name>.img`: TempleOS installed by its own installer (`::/Misc/OSInstall.HC`, the VM path: C: and D:, FAT32), driven
  through the monitor once per ISO and cached in `~/.cache/gamec` (`--cache`, `--reinstall`, `--hd-mb`). The game goes
  into `C:/Home/<Name>` and `C:/Home/Backend` with mtools; `C:/Home/Once.HC` (run by the first terminal at every boot,
  `HomeSys.HC`) includes the game's `launch` line. TempleOS's master boot loader waits at "Selection:" forever, so the
  MBR code (not the partition table) is replaced by `tools/mbr.asm` (boots partition 1 like TempleOS's stage 2).
- `<Name>-install.img`: the `build` disk without AUTOTEST; its `INSTALL.HC` runs the game's own `INSTALL.HC` if it has one.
- `run.sh` (Linux/macOS: KVM if usable, else TCG; first audio backend QEMU has for the PC speaker; gtk/cocoa window),
  `run.bat` (Windows), `README.txt` (`--readme`, with `{{TITLE}} {{VERSION}} {{NAME}} {{LAUNCH}}`), `TEMPLEOS.txt`
  (the public-domain statement), `--notice` copied as `.txt`.

`play` copies `run.sh` and the image to `<dist>/.play/bundle`, starts it with `-display none` and a monitor socket, and
runs a script (`tosvm.mjs` `runPlay`): `waitscreen`, `key`, `keyuntil`, `type`, `shot`, `poweroff`, `boot`,
`expect-file` (read from the image's C: with mtools). Screen text is matched at all 64 pixel offsets, so text a game
draws off the 8x8 grid is found.

`tosvm.mjs` holds the QEMU driver shared by `run`, `dist` and `play`.

Needs `qemu-system-x86_64`, `mkfs.fat` and `mcopy` (`apt-get install qemu-system-x86 dosfstools mtools`), and
`convert` (ImageMagick) for PNG screenshots. The TempleOS ISO is on branch `claude/3d-env-setup-4t39tp` at
`ISO/TempleOS.ISO` (keep it out of other branches: `git show origin/claude/3d-env-setup-4t39tp:ISO/TempleOS.ISO > TempleOS.ISO`).

How `run` drives the live CD: it reads the screen by matching 8x8 cells of QEMU `screendump` against the kernel's own
font (`Kernel/FontStd.HC`), answers `n` to "Install onto hard drive" and "Take Tour", types `MountIDEAuto;` and
`#include "C:/AUTOTEST"` with `sendkey`. AUTOTEST sets `blkdev.boot_drv_let` to the game disk and `HomeSet("::/Home")`
(the CD is read only), runs the tests inside `ExePutS` (a compile error is caught, not fatal), then `HostDocDump`
sends the terminal text to COM1: every compiler error and warning arrives with its `[file,line]`.

On an installed TempleOS: attach the image as a hard disk, `MountIDEAuto;` (or `Mount;`), then `#include "D:/INSTALL"`
with the letter it reports.

## Known limits

- Tests that wait for a key (ThirdTemple's `T2Keys`) cannot finish headless; `Tests/Auto.HC` leaves them out and `tests.templeos_auto` points at it.
- The disk carries `.HC .HH .DD .TXT .DAT` only, with names in 8.3; `"disc_exclude"` in `shadw.json` names host-only folders.
- Screen reading is exact only for text drawn on the 8x8 grid; game graphics read as noise, which is fine for prompts.
- `--play` scripts are timed, not synchronised: the game clock also runs in real time.
- `dist` needs the ISO only to build; a bundle does not contain it (the installed disk is TempleOS).
- The boot ISO is not in this repository. The upstream tree here is source; booting it needs the ISO, which the
  compiler in this tree cannot produce without already running TempleOS.


## The shared runtime (`Lib/`)

`Lib/Load.HC` is include-guarded; a game does `#include "::/Home/Backend/Lib/Load"` (the staged tree and the bundle both carry `Backend/Lib`).

| Module | What it gives | State |
|---|---|---|
| `Host.HC` | `HostLog`, `HostDone`, `HostDocDump`: the serial verdict | verified (all games) |
| `Gfx.HC` | `GxPoly` (convex scanline polygon), `GxLine` (thick line) | verified (Last Frequency suite; ThirdTemple still compiles) |
| `View3.HC` | a software 3D view: one camera, near-plane-clipped painter's polygons, `V3Box`, `V3Prism`, `V3Wall`, `V3Line`, flat cast shadows, cel-style edge lines, edge counters (`v3_npoly`, `v3_nline`) for the edge budget, `V3Wall4`/`V3Tri` (any convex quad or triangle, for reveals and openings), `V3Cyl` (a smooth column with three flat tones by the angle to the lamp, ink only on the silhouette and terminators) | verified (Last Frequency's first-person tower) |

Nothing else is lifted yet. Next candidates, in order of how little game is in them: the UI target system (rectangles, hover, Tab and arrows, Enter), the input poll with test injection, the palette with a dim level.
