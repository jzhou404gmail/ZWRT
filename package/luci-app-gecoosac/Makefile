# Copyright (C) 2024 Openwrt.org
#
# This is free software, licensed under the Apache License, Version 2.0 .
#

# Local hardening on top of upstream 2.2 (see docs/ZWRT-gecoosac-可行性分析.md):
#   - conffiles: protect /etc/config/gecoosac (upstream pointed at /etc/gecoosac,
#     which is the runtime LevelDB directory, not a config file)
#   - LUCI_DEPENDS: list luci-lua-runtime explicitly (luci.mk also adds it)
#   - root/lib/upgrade/keep.d/gecoosac: make sysupgrade back up the AC database
#   - luasrc/model/cbi/gecoosac.lua: do not interpolate upload_dir into rm -rf

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-gecoosac
PKG_VERSION:=2.2
PKG_RELEASE:=6

LUCI_TITLE:=LuCI Support for gecoosac
LUCI_DEPENDS:=+luci-compat +luci-lua-runtime +gecoosac
LUCI_PKGARCH:=all

define Package/$(PKG_NAME)/conffiles
/etc/config/gecoosac
endef

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
