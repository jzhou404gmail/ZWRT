# SPDX-License-Identifier: GPL-2.0-only
#
# ZWRT LuCI label tweaks.
#
# The LuCI base menu ships a top-level "NAS" group (admin/nas).  The ZWRT
# builds historically presented the Samba page as "网络共享"; keep that label
# without patching the feeds tree (which `scripts/feeds update` would revert).

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-zwrt-ui
PKG_VERSION:=1.0.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only

LUCI_TITLE:=ZWRT LuCI menu label tweaks
LUCI_DEPENDS:=+luci-base
LUCI_PKGARCH:=all

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
