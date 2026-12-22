# SPDX-License-Identifier: GPL-2.0-only
#
# ZTE ZXHN F4610U (ZX279131, 512 MiB DDR3, 256 MiB SPI-NAND, 4x GbE,
# dual PCIe MT7916D Wi-Fi 6, USB 3.0 + USB 2.0, 10G-EPON / GN28L97 BOSA)
#
# Generates initramfs FIT for RAM boot plus persistent UBI sysupgrade and
# factory-ubi images.  The stock bootrom/u-boot/kernel1 partitions are left
# untouched; kernel, rootfs and rootfs_data live in the kernel2 UBI volume.

define Device/zte_f4610u
  $(Device/zx279131-onu-ubi)
  DEVICE_VENDOR := ZTE
  DEVICE_MODEL := ZXHN F4610U
  DEVICE_DTS := zx279131-zte-f4610u
  SUPPORTED_DEVICES += zte,f4610u
  DEVICE_PACKAGES += kmod-mt7915e kmod-mt7916-firmware wpad-openssl zte-wlan-caldata \
                     pciutils usbutils iw ethtool i2c-tools
endef
TARGET_DEVICES += zte_f4610u
