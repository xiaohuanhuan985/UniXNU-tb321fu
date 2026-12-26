#!/usr/bin/env bash
# Copy the TB321FU firmware inputs off the tablet (read-only on the device).
# Needs: Android booted, adb authorized, root for `su` (KernelSU/Magisk) — or an adbd that
# already runs as root (KernelSU "ADB Root" toggle: adb shell id -u prints 0).
# usage: scripts/dump-firmware.sh [OUT_DIR=firmware-dump]
#        SLOT=_b scripts/dump-firmware.sh   (the inactive slot, read-only)
set -euo pipefail
OUT=${1:-firmware-dump}
SLOT_PARTS="uefi xbl xbl_config abl imagefv uefisecapp vendor_boot boot dtbo vbmeta"
mkdir -p "$OUT"

adb get-state >/dev/null
if [ "$(adb shell id -u 2>/dev/null | tr -d '\r')" = "0" ]; then
  AS_ROOT=()            # adbd already root (KernelSU ADB Root)
else
  AS_ROOT=(su -c)       # ask the root manager
fi
slot=${SLOT:-$(adb shell getprop ro.boot.slot_suffix | tr -d '\r')}
echo "slot: ${slot:-none}  root-mode: ${AS_ROOT[*]:-adbd}"

rd() { adb exec-out "${AS_ROOT[@]}" "$1"; }
rs() { adb shell "${AS_ROOT[@]}" "$1" | tr -d '\r'; }

for p in $SLOT_PARTS; do
  name="$p$slot"
  if ! rs "test -e /dev/block/by-name/$name" >/dev/null 2>&1; then
    name=$p  # non-A/B partition
    rs "test -e /dev/block/by-name/$name" >/dev/null 2>&1 || { echo "skip $p (absent)"; continue; }
  fi
  # Stream straight to the host: no temp file on the device.
  rd "cat /dev/block/by-name/$name" > "$OUT/$name.img"
  size=$(rs "blockdev --getsize64 /dev/block/by-name/$name")
  [ "$(wc -c < "$OUT/$name.img")" -eq "$size" ] || { echo "short read: $name"; exit 1; }
  echo "dumped $name ($size bytes)"
done

# Live device tree (ABL-filled /memory and /reserved-memory): regenerate dts/tb321fu.dts from it.
rd "cat /sys/firmware/fdt" > "$OUT/live-fdt.dtb"
echo "dumped live-fdt.dtb ($(wc -c < "$OUT/live-fdt.dtb") bytes)"
rd "cat /proc/cmdline" > "$OUT/proc-cmdline.txt"
rd "cat /proc/device-tree/qcom,msm-id 2>/dev/null | od -An -tx1" > "$OUT/msm-id.txt" || true

{
  echo "# device facts ($(date -u +%FT%TZ))"
  adb shell getprop ro.product.model
  adb shell getprop ro.product.name
  adb shell getprop ro.boot.hardware.sku
  adb shell getprop ro.boot.slot_suffix
  adb shell getprop ro.boot.verifiedbootstate
  adb shell getprop ro.boot.flash.locked
  adb shell getprop ro.vendor.bootloader
  adb shell getprop ro.build.display.id
  adb shell getprop ro.vendor.display.paneltype 2>/dev/null || true
  rs "cat /sys/devices/soc0/soc_id; cat /sys/devices/soc0/revision; cat /sys/devices/soc0/serial_number"
  adb shell grep MemTotal /proc/meminfo
  adb shell head -30 /proc/cpuinfo
  rs "ls -l /dev/block/by-name/"
  adb shell cat /proc/partitions
} | tr -d '\r' > "$OUT/device-facts.txt"

(cd "$OUT" && sha256sum *.img live-fdt.dtb > SHA256SUMS)
echo "done: $OUT (do not commit it; the serial number in device-facts.txt is the ADT seed)"
