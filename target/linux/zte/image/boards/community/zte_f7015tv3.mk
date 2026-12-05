# SPDX-License-Identifier: GPL-2.0-only
#
# ZTE ZXHN F7015TV3 (China Telecom 10G PON gateway): ZX279133, 512 MiB DDR3,
# 256 MiB SPI-NAND, 1x 2.5G RTL8221B + 3x 1G, no Wi-Fi, 1x FXS.
# Vendor dump: GN28L96/97 BOSA (XG-PON + 10G-EPON), same U-Boot
# V4.3.0P1N16 20240326162709 as F7005MV3, 4 MiB "parameter tags" with a
# 256 KiB JFFS2 at 0x3C0000 (paramtag + BOB calibration), and vendor bootargs
# root=/dev/mtdblock12.
# Layout follows G7615AV5: keep 0x0..0x1700000 intact (including the full
# 4 MiB parameter tags), put a bare FIT at the OEM kernel1 start, and use
# the remaining 217 MiB as shared UBI.

define Device/zte_f7015tv3
  $(Device/zte-xgpon-onu-nand-ubi)
  DEVICE_VENDOR := ZTE
  DEVICE_MODEL := ZXHN F7015TV3
  DEVICE_DTS := zx279133-zte-f7015tv3
  KERNEL_SIZE := 16384k
  SUPPORTED_DEVICES += zte,f7015tv3 zte,zxhn-f7015tv3
endef
TARGET_DEVICES += zte_f7015tv3
