# AGENTS.md — UniXNU-tb321fu

Read this before changing the repository. It is the Lenovo Legion Y700 Gen 3 (TB321FU, SM8650) UniXNU device repository.

## Current state (2026-12-26)

- Target tablet: TB321FU, 16 GB SKU, **locked bootloader (no BL unlock) + KernelSU root**. Never attempt to
  unlock the bootloader; flashing uses the locked-BL testkey route ported from tb710fu:
  stock `vbmeta_a`/`boot_a` are AOSP testkey signed (`2597c218…`), so `scripts/avb/avbsign.py` +
  `scripts/sign-images.sh` produce slot-b `boot_b`/`vendor_boot_b`/`vbmeta_b`, `scripts/flash-slot-b.sh`
  writes slot b only from rooted Android, `scripts/slot-b-retry.py` trims boot_b's retry count.
- `firmware-dump/` holds the read-only device dump (gitignored). Its facts are summarised in `docs/dump-facts.md`.
- `dts/tb321fu.dts` is generated from `firmware-dump/live-fdt.dtb` by `scripts/gen-board-dts.py`.
  The live FDT is the authoritative source for `/memory` (13 GiB @0x8c0000000 on this 16 GB SKU) and
  `/reserved-memory` (33 no-map regions). Do not hand-edit; regenerate.
- `board.toml` boot/payload values match the stock headers (`header_version 4`, page 4096, ramdisk addr
  0x1000000); `unixnu vendor_boot --verify-against` reproduces the stock `vendor_boot_a.img` byte for byte.
- `uefi/.../MemoryMapLib.c`: PIL_Reserved / RAM_High updated from the live dump, Display_Demura removed; the rest
  is still the tb710fu SM8650 table — diff against `xbl_config_a.img` / `uefiplat.cfg` before trusting it.

## Hard rules

- **Never invent hardware values.** Every address, size, GPIO and strap must trace to a source (live dump,
  mainline TB321FU DTB, or a named sibling board with an explicit `TODO(tb321fu)`). When a value is inherited
  from tb710fu, keep the TODO.
- Never commit `firmware-dump/`, `local.toml`, `unique_chip_id`, or the SoC serial (the serial is the ADT seed).
- Keep `porting.toml` in sync with what is actually verified; host-verified evidence needs the command, the
  40-hex commit and the result.

## Verification (host, no device needed)

```bash
python3 scripts/gen-board-dts.py --selftest
python3 scripts/check-memory-map.py --selftest && python3 scripts/check-memory-map.py
dtc -q -I dts -O dtb -i <UniXNU-sm8650-common>/dts -o /tmp/tb321fu.dtb dts/tb321fu.dts
python3 UniXNU/scripts/porting-record.py check --device .
# real checks: python3 UniXNU/unixnu defconfig tb321fu_defconfig -D . ; python3 UniXNU/unixnu status -D .
# vendor_boot layout: python3 UniXNU/unixnu vendor_boot --stock firmware-dump/vendor_boot_a.img --ramdisk none --verify-against -o /tmp/vb.img -D .
```

## Layout

- `board.toml` / `feeds.toml` / `configs/` / `dts/` — board configuration and device tree.
- `uefi/` — Mu-Silicium overlay (tb321fuPkg, Resources/Configs/tb321fu.toml).
- `package/` + `scripts/build-platform-power.py` — PMGR bridge for the iPadOS 17 arm64 profile (unchanged from tb710fu).
- `patches/xnu/series` — empty; tb710fu's ramoops patch is board-specific and must be re-derived for TB321FU.
- `porting.toml` — 13-area structured record validated by UniXNU's checker.

## Build hosts

Kernel and firmware builds need macOS (Xcode) or the Linux toolchain, not Windows. Use
`.github/workflows/package.yml` (checks on ubuntu, kernel on macos-26).
