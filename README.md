# UniXNU-tb321fu — 联想拯救者 Y700 三代（TB321FU）iPadOS 移植

目标：在 **Lenovo Legion Y700 Gen 3（TB321FU，SM8650 / 骁龙 8 Gen 3）** 上运行 UniXNU 的 iPadOS。
当前状态：**设备仓库已解析（`unixnu defconfig/status` 通过）+ 实机固件已只读抓取**（16 GB SKU，`docs/dump-facts.md`），
设备树用实机 live FDT 生成并可编译，`vendor_boot` 重打包布局经原厂镜像验证逐字节一致。
**尚未**：UEFI 固件构建、内核编译、实机启动（需 macOS/Linux 构建机）。

> 目标机为准入条件特殊的一台：**bootloader 锁定（未解锁 BL）+ KernelSU root**。抓取是在 KernelSU 管理器里
> 打开 “ADB Root” 后以 `adb shell`（uid 0）只读完成，没有刷写任何分区。后续刷写走 tb710fu 的锁 BL 路线
> （testkey AVB 签名 + slot B），不需要解 BL。

## 硬件事实（来源：实机 `firmware-dump/live-fdt.dtb` + 主线 `sm8650-lenovo-tb321fu.dtb`）

| 项目 | 值 |
| --- | --- |
| 型号 / 兼容 | `lenovo,tb321fu`, `qcom,sm8650`；实机 FDT: `qcom,kirby-qrd` / `qcom,kirby`（代号 kirby / kiwi） |
| SoC | SM8650：2×Cortex-A520 + 5×Cortex-A720 + 1×Cortex-X4（**8 核全开**，实机 cpuinfo 一致） |
| 内存 | 本机 16 GB SKU；live FDT 最大连续 DDR 段 = **`0x8c0000000` 起 13 GiB**（`0x8c0000000`+5 GiB 与 `0xa00000000`+8 GiB 相邻合并） |
| GPU | Adreno 750（`qcom,adreno-43051401`），GMU `qcom,adreno-gmu-750.1` |
| 面板 | Novatek NT36523 DSC Video，1600×2560 原生、旋转 90°，复位 GPIO 133；**本机 cmdline 为 BOE 变体**（`msm_drm.dsi_display0=qcom,mdss_dsi_kirby_nt36523_boe_dsc_vid`），主线 DT 只描述 CSOT；背光 ktz8866 |
| 触控 | Novatek NT36523N（SPI），复位 GPIO 161，中断 GPIO 162，9.6 MHz，支持手写笔 |
| 存储 | `qcom,sm8650-ufshc` + `qcom,sm8650-ufsphy` |
| 无线 | WCN7850（PCIe） |
| 保留内存 | live FDT `/reserved-memory`：38 个静态 `reg` 区（33 个 `no-map` 写入 dts）+ 11 个动态池；含 `mpss_region@8bc00000+0xf400000`、`hwfence-shmem@d4e23000+0x2dd000`、`splash_region@d5100000+0x2b00000` |
| 启动 | `boot` header v4（ramdisk=0、kernel 35 289 600 B）；`vendor_boot` v4：page 4096、kernel_addr `0x8000`、ramdisk_addr `0x1000000`、dtb `0x1f00000`、分区 96 MiB |

## 目录

| 路径 | 内容 |
| --- | --- |
| `board.toml` | 板级配置：SM8650、`ipados-17.7.11-21H461`（arm64）、固件卷 `TB321FUESP`、ADT 2 GiB 窗口 / chip_id 207 |
| `feeds.toml` | 固定 `loolooc/UniXNU-sm8650-common@0ecf7ae0e65e` |
| `configs/tb321fu_defconfig` | 内核配置（DT panic region、SHENG PMGR、构建 archives；UFS/Adreno 暂关） |
| `dts/tb321fu.dts` | **由实机 live FDT 生成**：`memory@8c0000000`（13 GiB）+ 33 个 `no-map` 保留区 |
| `scripts/gen-board-dts.py` | 从 live FDT（或主线 DTB）生成 dts；statically self-tested |
| `scripts/check-memory-map.py` | UEFI `Conv` 区 vs DTS `no-map` 重叠检查 |
| `scripts/dump-firmware.sh` | 实机只读抓取脚本（支持已 root 的 adbd 或 `su -c`） |
| `scripts/package.sh`、`build-platform-power.py`、`package/` | 打包与 iPadOS 17 PMGR 桥（未改动，来自 tb710fu） |
| `uefi/Platforms/Lenovo/tb321fuPkg/` | Mu-Silicium 板级包骨架；**已按实机 dump 更新** `PIL_Reserved`、`RAM_High`，移除 `Display_Demura`，其余行仍标 TODO 待 `uefi_a`/`xbl_config_a` 解析校正；`Binaries/tb321fu` 待从 `uefi_a` 提取 |
| `docs/dump-facts.md` | 本次实机 dump 的全部事实与镜像 SHA-256 |
| `porting.toml` | 13 个移植领域记录 |
| `proprietary-files.txt` | 固件输入清单（原始 dump 不入库） |

## 快速命令

```bash
git clone https://github.com/UniXNU/UniXNU.git
# 把本仓库克隆到 UniXNU 同级目录，名字为 UniXNU-tb321fu
python3 UniXNU/unixnu defconfig tb321fu_defconfig -D UniXNU-tb321fu
python3 UniXNU/unixnu status -D UniXNU-tb321fu
python3 scripts/gen-board-dts.py --selftest && python3 scripts/check-memory-map.py --selftest

# 重新生成设备树（用已抓取的 dump，不入库）
python3 scripts/gen-board-dts.py <主线 sm8650-lenovo-tb321fu.dtb> firmware-dump/live-fdt.dtb --dtc dtc > dts/tb321fu.dts
dtc -q -I dts -O dtb -i <UniXNU-sm8650-common>/dts -o /tmp/tb321fu.dtb dts/tb321fu.dts

# 校验原厂 vendor_boot 能被 UniXNU 工具逐字节重建
python3 UniXNU/unixnu vendor_boot --stock firmware-dump/vendor_boot_a.img --ramdisk none --verify-against -o /tmp/vb.img -D UniXNU-tb321fu
```

## 下一步

1. **Linux/macOS 构建机**（或 fork 后跑本仓库 `.github/workflows/package.yml`）：`unixnu fetch` → `unixnu build kernel`（跑两遍以链接 PMGR 桥）。
2. **Mu-Silicium 固件**：从 `uefi_a.img` 提取 vendor DXE 与 `uefiplat.cfg` → `Binaries/tb321fu`；按 `xbl_config_a.img` 本机内存图补全 `MemoryMapLib.c`。
3. **锁 BL 刷写路线（不需要解 BL）**：本机 `vbmeta_a` 是 AOSP testkey 签名（`2597c218…`），链 `boot`（回滚位置 3）/`recovery`/`vbmeta_system` 并哈希 `dtbo`/`init_boot`/`vendor_boot`；`boot_a` footer `rollback_index=1770249600`、`os_version=14`、`security_patch=2024-11-05`。已从 tb710fu 移植 `scripts/avb/`（`avbinfo.py`、`avbsign.py`、`testkey_rsa4096.pem`）、`scripts/sign-images.sh`、`scripts/flash-slot-b.sh`、`scripts/android/flash-slot-b.sh`、`scripts/slot-b-retry.py`。
4. 依次打通：2560×1600 GOP 显示（BOE 面板）→ UFS/根卷 → GPU（复用 tb710fu-macos 的 A750 驱动）→ 触控 → Wi-Fi → 音频 → 电源。

## 锁 BL 路线（bootloader 保持锁定，全程不解 BL）

原厂 `vbmeta_a` 用 AOSP testkey 签名，所以我们可以用同一把 testkey 给自建镜像签名，ABL 会接受；写入只在 root 的 Android 里进行（KernelSU + ADB Root 或 `su -c`），不碰 slot a、不用 fastboot、不刷 EDL：

```bash
# 1) 构建内核后生成 boot.img 与 vendor_boot.img（vendor_boot 用原厂 vendor_boot_a 重打包，默认布局已验证逐字节一致）
unixnu status && unixnu build kernel -j "$(sysctl -n hw.ncpu)"   # 跑两遍链接 PMGR 桥
# 2) 用 testkey 签出 slot b 的三件套（boot_b / vendor_boot_b / vbmeta_b），自动带 boot_a 的 os_version/security_patch
bash scripts/sign-images.sh firmware-dump images                 # -> images/slot-b/ + SHA256SUMS
# 3) 只写 slot b（先把 slot a 整条 AVB 链拷进 slot b，再覆盖上面三个文件），先 dry run
bash scripts/flash-slot-b.sh images/slot-b
bash scripts/flash-slot-b.sh images/slot-b --write               # 备份旧 slot b 到 firmware-dump/slot-b-backup-<时间>/
# 4) 自行切到 slot b 后，把 boot_b 的重试次数从 7 改成 1，失败时更快回落 slot a
python scripts/slot-b-retry.py --write 1                         # 回滚：--restore firmware-dump/gpt-<disk>-<时间>
```

- slot b 的 AVB 链分区（`vbmeta vbmeta_system pvmfw dtbo vendor_boot init_boot recovery boot`）在实机 by-name 中全部存在；没有文件的从 slot a 拷贝。
- 写入前请确认 `MemoryMapLib.c` 剩余行已按 `xbl_config_a` 校正、UEFI FD 已构建；目前 `sign-images.sh` 已用实机 `vbmeta_a/boot_a` 的 dump 试签通过，但还没有可刷的 `images/boot.img`。

## 参考

- 移植文档：https://unixnu.com/zh/porting
- SM8650 主仓：https://github.com/loolooc/UniXNU-sm8650-common
- 同门参考（iPadOS 17 / macOS）：https://github.com/bmk-keyeast/UniXNU-tb710fu 、https://github.com/bmk-keyeast/UniXNU-tb710fu-macos
- TB321FU 主线内核与设备树：https://github.com/GUF296/tb321fu-linux 、https://github.com/GUF296/ubuntu-y700-build-ci
