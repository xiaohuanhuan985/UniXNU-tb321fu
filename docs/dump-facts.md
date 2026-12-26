# TB321FU 实机 dump 事实（2026-12-26）

采集自一台联想拯救者 Y700 三代 **TB321FU**（16 GB RAM SKU）：Android 14 / ZUI 16.1.11.072，
slot `_a`，bootloader 锁定（`ro.boot.flash.locked=1`，`verifiedbootstate=green`，**未解锁 BL**），
KernelSU 以内核模块方式加载（`kernelsu` 在 `/proc/modules`，管理器 `me.weishu.kernelsu` v3.2.4），
在 KernelSU 设置里打开 "ADB Root" 后 adbd 以 root 运行（`adb shell id` → `uid=0 context=u:r:ksu:s0`），
由此完整抓取了下列镜像（未刷写、未修改任何分区）。

原始镜像在 `firmware-dump/`（**不入库**，只读抓取）。SHA-256 见该目录 `SHA256SUMS`，关键哈希：

| 镜像 | 大小 | SHA-256 |
| --- | --- | --- |
| `uefi_a.img` | 5 242 880 | `c128856f9b5c873af8b0330d2172e8e927d64ed4ebd527c59b9b86753326ef9e` |
| `xbl_a.img` | 3 670 016 | `cf7facc35de36399b335c862b971c9fcd8ca61ba1803a321bf5765c5dcdb1206` |
| `xbl_config_a.img` | 245 760 | `3bdbaea197cb7685e4ded9854f353ae044a84d0151cec7838d9bcf5d66f4619a` |
| `abl_a.img` | 1 048 576 | `40efb537462ebafcd547105d044985ac9d228a00659d88cce13336bb62486628` |
| `imagefv_a.img` | 2 097 152 | `e0119e7bfe8caf57d5a5449a8215c7d56d54e31946d667fe73fff39ad62018b9` |
| `uefisecapp_a.img` | 2 097 152 | `d07e5d2d0d1bcc6e1aa2af62dc44b51b03f7c65dd07fada034cbf5d4f348313f` |
| `vendor_boot_a.img` | 100 663 296 | `7a55e3f9d09226d32a72045ce65e6c15d255b6393a972f2707988e92e8bd15a8` |
| `boot_a.img` | 100 663 296 | `095946d7701c7eccdd6b26840fd2622298e77bb8b56012720a029f8171ff6344` |
| `dtbo_a.img` | 25 165 824 | `5441f1b9f7dd4d59601a994e9f02f1a8f2cf5218edc1ffa64a06e90263bd3a1f` |
| `vbmeta_a.img` | 65 536 | `64bc4144e14d48246c65fc18528a7896dad44bdb1bf5e79bf277fb1dbbc21274` |
| `live-fdt.dtb` | 1 021 998 | `9c1f0b4ef649159426989eb9eba6343c5e9f8d98de00fc65a5abe3a2af083077` |

## 设备信息

- `ro.product.model` / `ro.product.device`: `TB321FU`，product `TB321FU_PRC`，固件 `TB321FU_CN_OPEN_USER_Q00040.0_U_ZUI_16.1.11.072_ST_241118`
- `MemTotal`: 15 641 792 kB（16 GB SKU）
- `/proc/cpuinfo`: 8 核，ARM implementer `0x41`，part `0xd80`(A520) ×2 / `0xd81`(A720) ×5 / X4 ×1 —— 与主线 DT 一致
- boot cmdline 关键项：`msm_drm.dsi_display0=qcom,mdss_dsi_kirby_nt36523_boe_dsc_vid`（**本机面板为 BOE 变体**，主线 DT 只写了 CSOT 节点），`firmware_class.path=.../kiwi`（代号 kiwi/kirby）
- `qcom,msm-id`: `0x22d` (557) 与 `0x241` (577) 两族；`/sys/devices/soc0/soc_id` = 577，revision = 1

## live FDT（`/sys/firmware/fdt`，ABL 填充）

- model: `Qualcomm Technologies, Inc. Kirby QRD`（`qcom,kirby-qrd` / `qcom,kirby` / `qcom,qrd`）
- `/memory reg`（16 GB SKU）各段（hex 地址 + 长度，仅列 >4 MiB 的 DDR 段）：
  `0x816e0000+0x320000`、`0x81f20000+0x580000`、`0x82800000+0x2000000`、`0x84a00000+0x2100000`、
  `0xa1f80000+0x80000`、`0xa2400000+0x32a23000`、`0xd5100000+0x2f00000`、`0xe1bb0000+0x1dc50000`、
  `0xffe00000+0x200000`、`0x880000000+0x2f700000`、`0x8b0000000+0x8f00000`、`0x8c0000000+0x140000000`、`0xa00000000+0x200000000`
- 合并连续段后最大一段：**`0x8c0000000` 起 13 GiB（到 `0xc00000000`）** → `dts/tb321fu.dts` 的 `memory@8c0000000`
- `/reserved-memory`：38 个带 `reg` 的静态区（另有 qseecom/cma 等 11 个动态池），比主线 DT 多出
  `mpss_region@8bc00000+0xf400000`、`mpss_dsm_region@86b00000+0x4900000`、`mpss_dsm_region_2@8b400000+0x800000`、
  `qlink_logging_region@84800000+0x200000`、`chipinfo_region@81cf4000+0x1000`、`lost_reg_mem@9b09c000+0x4000`、
  `q6_mpss_dtb_region@9b000000+0x80000`、`adsp_mhi_region@81f00000`（主线为 0x20000，实机 0x20000 一致）等；
  无 `pvmfw@824a0000` 节点。生成器已改为直接取 live FDT 的 `/reserved-memory`（33 个写 `no-map`）。

## boot / vendor_boot 头

- `boot_a.img`: `ANDROID!`，`header_version=4`，`header_size=1584`，`kernel_size=35 289 600`，`ramdisk_size=0`，cmdline 为空
- `vendor_boot_a.img`: `VNDRBOOT`，`header_version=4`，`page_size=4096`，`kernel_addr=0x8000`，`ramdisk_addr=0x1000000`，
  `vendor_ramdisk_size=8 636 988`，`tags_addr=0x100`，`dtb_size=5 331 127`，`dtb_addr=0x1f00000`，ramdisk table 1 项 × 108 B，分区大小 96 MiB
- `unixnu vendor_boot --stock firmware-dump/vendor_boot_a.img --ramdisk none --verify-against`：
  **“reproduces byte for byte from its own ramdisk”** → UniXNU 的 vendor_boot v4 重打包布局适用于 TB321FU（默认 ramdisk 地址即原厂 `0x1000000`）
- 因此 `board.toml` 不需要自定义 `base`/`pagesize`/`--ramdisk-addr`，payload 64 MiB 可放入 96 MiB 的 vendor_boot 分区

## uefi_a

- 文件以 ARM64 ELF 头（`7f 45 4c 46`）开始，偏移 `0x1028` 处有 1 个 `_FVH` 固件卷
- 内含 `UefiPlatCfg.c` / `uefiplat.cfg` 解析代码与 `DxeCore.efi`（`PlatConfigFileName = "uefiplatLA.cfg"`）
- 尚未提取：vendor DXE 驱动集与 `uefiplat.cfg` 文本 → `uefi/.../Binaries/tb321fu/`

## 尚未采集（需要后续 dump）

- GPT 表与 `userdata` 几何（`/proc/partitions` 已记入 `device-facts.txt`，GPT 未单独读）
- 面板复位/触控的实机 pinctrl 寄存器（主线 DT 已给出 GPIO 133 / 161 / 162，未在实机验证）
- WCN7850 / 音频 / 电池的固件文件（vendor 分区内，未拉取）
