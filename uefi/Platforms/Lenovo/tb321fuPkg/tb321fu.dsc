##
#
#  Copyright (c) 2011 - 2022, ARM Limited. All rights reserved.
#  Copyright (c) 2014, Linaro Limited. All rights reserved.
#  Copyright (c) 2015 - 2020, Intel Corporation. All rights reserved.
#  Copyright (c) 2018, Bingxing Wang. All rights reserved.
#  Copyright (c) Microsoft Corporation.
#
#  SPDX-License-Identifier: BSD-2-Clause-Patent
#
##

################################################################################
#
# Defines Section - statements that will be processed to create a Makefile.
#
################################################################################
[Defines]
  PLATFORM_NAME                  = tb321fu
  PLATFORM_GUID                  = 7A4D3C21-9B5E-4F60-8C2D-3E1A5B6C7D21
  PLATFORM_VERSION               = 0.1
  DSC_SPECIFICATION              = 0x00010005
  OUTPUT_DIRECTORY               = Build/tb321fuPkg
  SUPPORTED_ARCHITECTURES        = AARCH64
  BUILD_TARGETS                  = RELEASE|DEBUG
  SKUID_IDENTIFIER               = DEFAULT
  FLASH_DEFINITION               = tb321fuPkg/tb321fu.fdf
  USE_CUSTOM_DISPLAY_DRIVER      = 0

  #
  # 0 = Mu drivers only. ABL's display keeps scanning out and SimpleFbDxe draws on it.
  # 1 = also load the stock Qualcomm drivers (SMEM, clocks, RPMh, UFS, USB, ...).
  #     First device boot (2026-11-11): the panel went black with the backlight on
  #     while they loaded, as on UniXNU's sheng (SM8550) reference.
  #
  TB321FU_VENDOR_HW              = 0

  #
  # 0 = SM8650-AA
  # 1 = SM8650-Q-AA
  # 2 = SM8650-AB
  # 3 = SM8650-Q-AB
  # 4 = SM8650-AC
  #
  # TODO(tb321fu): confirm SM8650 variant from /sys/devices/soc0/soc_id (scripts/dump-firmware.sh).
  # Inherited from tb710fu (SM8650Q-AB -> 3). Mainline TB321FU DT: qcom,msm-id = <696 0x20000>.
  SOC_TYPE                       = 3

!include LanaiPkg/LanaiPkg.dsc.inc

!if ($(USE_CUSTOM_DISPLAY_DRIVER) == 1) && ($(TB321FU_VENDOR_HW) == 0)
  !error The stock DisplayDxe chain needs TB321FU_VENDOR_HW = 1
!endif

[PcdsFixedAtBuild]
  #
  # DDR Memory
  #
  gArmTokenSpaceGuid.PcdSystemMemoryBase|0x80000000

  #
  # UEFI Stack
  #
  gArmPlatformTokenSpaceGuid.PcdCPUCoresStackBase|0xA760D000
  gArmPlatformTokenSpaceGuid.PcdCPUCorePrimaryStackSize|0x40000

  #
  # SMBIOS
  #
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemManufacturer|"Lenovo"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemRetailModel|"TB321FU"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemModel|"Legion Y700 Gen 3"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemRetailSku|"TB321FU"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemBoardModel|"TB321FU"

  #
  # Simple Frame Buffer
  # NT36523 CSOT dual-DSI DSC panel, 1600x2560 native (portrait), rotation 90 in the mainline DTS.
  # TODO(tb321fu): confirm the ABL splash orientation/stride on the device (2560x1600 landscape assumed).
  #
  gSiliciumPkgTokenSpaceGuid.PcdFrameBufferWidth|2560
  gSiliciumPkgTokenSpaceGuid.PcdFrameBufferHeight|1600
  gSiliciumPkgTokenSpaceGuid.PcdFrameBufferColorDepth|32

  #
  # Platform PEI
  #
  gQcomPkgTokenSpaceGuid.PcdPlatformType|"LA"
!if $(TB321FU_VENDOR_HW) == 0
  # sheng: PlatformPeim otherwise scans the stock UEFI's leftover FD window for XBL HOBs
  # that only the vendor drivers read.
  gQcomPkgTokenSpaceGuid.PcdBuildXblHobs|FALSE
!endif

[LibraryClasses]
  #
  # Memory Libraries
  #
  MemoryMapLib|tb321fuPkg/Library/MemoryMapLib/MemoryMapLib.inf

  #
  # QCOM Libraries
  #
  ConfigurationMapLib|tb321fuPkg/Library/ConfigurationMapLib/ConfigurationMapLib.inf

  #
  # UniXNU
  #
  UniXNULib|UniXNUPkg/Library/UniXNULib/UniXNULib.inf
  FdtLib|MdePkg/Library/BaseFdtLib/BaseFdtLib.inf

[Components]
  #
  # ACPI Tables
  #
  #tb321fu/AcpiTables.inf

  #
  # UniXNU boot manager, payload RAM disk and the Darwin loader
  #
  UniXNUPkg/Application/UniXNU/UniXNU.inf
  UniXNUPkg/Driver/UniXNUDxe/UniXNUDxe.inf
  UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf
  DarwinBootPkg/Driver/DarwinBoot.inf
