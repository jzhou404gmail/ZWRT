#!/bin/sh
# Re-apply the Cortex-A53 (ARMv8.0, no LSE) fix to the naiveproxy feed
# package after `./scripts/feeds update -a`.
#
# The OpenWrt aarch64 toolchain libgcc ships LSE outline-atomic helpers;
# naively linking them into naiveproxy produces "Illegal instruction" on
# Cortex-A53 (ZX279133).  The patch forces -march=armv8-a and disables
# outline atomics for the Chromium/Naive build.

set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
pkg="$root/feeds/packages/net/naiveproxy"
patch="$root/scripts/patches/naiveproxy-200-aarch64-no-lse.patch"

[ -d "$pkg" ] || { echo "naiveproxy feed package not found: $pkg" >&2; exit 1; }
[ -f "$patch" ] || { echo "patch not found: $patch" >&2; exit 1; }

mkdir -p "$pkg/patches"
cp -f "$patch" "$pkg/patches/200-aarch64-no-lse.patch"
sed -i 's/^PKG_RELEASE:=1$/PKG_RELEASE:=2/' "$pkg/Makefile"
echo "naiveproxy A53 no-LSE patch applied; rebuild with: make package/naiveproxy/compile"
