# SPDX-License-Identifier: GPL-2.0-only
#
# ZX279131 sysupgrade platform hooks.
#
# F4610U persistent layout: stock bootrom/u-boot/kernel1 stay read-only;
# the 201.5 MiB kernel2 partition is a dynamic UBI carrying the FIT kernel,
# squashfs rootfs and rootfs_data overlay.

RAMFS_COPY_BIN='nandwrite nanddump flash_erase sha256sum head ubiattach ubidetach ubiformat ubimkvol ubirmvol ubirsvol ubiupdatevol ubiblock'

REQUIRE_IMAGE_METADATA=1

CI_UBIPART="kernel2"
CI_KERNPART="kernel"
CI_ROOTPART="rootfs"
CI_SKIP_KERNEL_MTD=1

platform_check_image() {
	local board="$(board_name)"

	[ "$#" -gt 1 ] && return 1

	case "$board" in
	zte,f4610u)
		[ -n "$(find_mtd_index "$CI_UBIPART")" ] || {
			echo "sysupgrade: $CI_UBIPART partition not found" >&2
			return 1
		}
		return 0
		;;
	*)
		echo "sysupgrade is not enabled yet for $board (initramfs profile)" >&2
		return 1
		;;
	esac
}

platform_do_upgrade() {
	local board="$(board_name)"

	case "$board" in
	zte,f4610u)
		nand_do_upgrade "$1"
		;;
	*)
		default_do_upgrade "$1"
		;;
	esac
}
