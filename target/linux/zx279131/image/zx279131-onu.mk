# SPDX-License-Identifier: GPL-2.0-only
#
# Shared ZX279131 GPON / XG-PON ONU Device Templates
#
# "Add 2 Files & Run" workflow for new ZX279131 boards:
#   1. Add files/arch/arm64/boot/dts/zte/zx279131-<vendor>-<model>.dts
#      (#include "zx279131.dtsi") describing only board-specific memory,
#      flash partitions, Ethernet port/PHY map, optical BOSA GPIO/I2C, LEDs,
#      and keys.
#   2. Add image/boards/<vendor>_<model>.mk inheriting $(Device/zx279131-onu)
#      and add a matching board_name case in base-files/etc/board.d/02_network.

ZX279131_ONU_COMMON_PACKAGES := \
	kmod-zx279131-pon \
	zx279131-pon-tools \
	luci-app-zx279131-pon \
	luci-i18n-zx279131-pon-zh-cn \
	kmod-gpio-button-hotplug \
	kmod-usb-ledtrig-usbport \
	dnsmasq-full \
	firewall4 \
	nftables-json \
	luci-base \
	luci-mod-admin-full \
	luci-app-firewall \
	luci-i18n-base-zh-cn \
	luci-i18n-firewall-zh-cn \
	luci-app-package-manager \
	luci-i18n-package-manager-zh-cn \
	luci-theme-bootstrap \
	luci-theme-design \
	luci-proto-ipv6 \
	luci-proto-ppp \
	ppp \
	ppp-mod-pppoe \
	odhcp6c \
	odhcpd-ipv6only \
	dropbear \
	uhttpd \
	uhttpd-mod-ubus \
	uhttpd-mod-ucode \
	rpcd \
	rpcd-mod-luci \
	rpcd-mod-ucode \
	rpcd-mod-file

define Device/zx279131-onu
  DEVICE_VENDOR := ZTE
  DEVICE_PACKAGES := $(ZX279131_ONU_COMMON_PACKAGES)
endef

# Persistent NAND/UBI layout: kernel + squashfs rootfs + rootfs_data live in
# the board's 201.5 MiB kernel2 dynamic UBI partition.  The stock bootrom,
# u-boot and kernel1 partitions stay read-only for recovery.
define Device/zx279131-onu-ubi
  $(Device/zx279131-onu)
  BLOCKSIZE := 128k
  PAGESIZE := 2048
  KERNEL_IN_UBI := 1
  IMAGES := sysupgrade.bin factory-ubi.bin
  IMAGE/sysupgrade.bin := sysupgrade-tar | append-metadata
  IMAGE/factory-ubi.bin := append-ubi
  DEVICE_PACKAGES += mtd ubi-utils nand-utils block-mount
endef
