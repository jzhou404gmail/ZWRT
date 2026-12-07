#!/bin/sh
# Build ONE-TIME minimal RAM-boot initramfs images for TTL/U-Boot flashing.
#
# Why: the normal build uses the full .config, so every device gets a ~49 MB
# initramfs.itb that carries luci/passwall/python/... which the flasher never
# needs.  This script temporarily swaps in a trimmed config (same kernel and
# kmods, big userland packages removed, luci core kept), builds the initramfs
# for every enabled device, archives the .itb files, restores the real .config
# and turns CONFIG_TARGET_ROOTFS_INITRAMFS back off so ordinary builds stay
# fast.
#
# Because that build also emits SLIM sysupgrade images, the script moves them
# to 固件备份/initramfs/slim/ and rebuilds the full release images at the end.
# Set NO_REBUILD=1 to skip that rebuild (bin/ then has no sysupgrade image).
#
# Usage:  ./scripts/build-rescue-initramfs.sh
# Output: 固件备份/initramfs/*.itb   (one per device, reusable forever)
#
set -e

cd "$(dirname "$0")/.."
TOPDIR="$(pwd)"
[ -f .config ] || { echo "ERROR: no .config in $TOPDIR"; exit 1; }

ARCHIVE="$TOPDIR/固件备份/initramfs"
mkdir -p "$ARCHIVE"
cp .config .config.main
echo "== saved .config -> .config.main"

# ---------------------------------------------------------------------------
# 1) Trim the config: keep kernel + all kmods + base system + flashing tools,
#    drop the heavyweight userland that only inflates the initramfs.
#    The kernel configuration is untouched, so no kernel rebuild is triggered.
# ---------------------------------------------------------------------------
python3 - <<'PY'
import re

path = '.config'
lines = open(path).read().split('\n')

# Packages that are only useful on the installed system, never in a flasher.
# NOTE: keep the LuCI core and its Lua runtime.  Dropping *all* luci packages
# leaves luci-base without luci-lua-runtime ("module 'luci.ucodebridge' not
# found") and any accidentally flashed slim sysupgrade has a dead web UI.
DROP_PREFIX = (
    'CONFIG_PACKAGE_luci-app-',
    'CONFIG_PACKAGE_passwall', 'CONFIG_PACKAGE_ssr', 'CONFIG_PACKAGE_xray',
    'CONFIG_PACKAGE_v2ray', 'CONFIG_PACKAGE_sing-box', 'CONFIG_PACKAGE_mihomo',
    'CONFIG_PACKAGE_openclash', 'CONFIG_PACKAGE_clash',
    'CONFIG_PACKAGE_python3', 'CONFIG_PACKAGE_perl', 'CONFIG_PACKAGE_ruby',
    'CONFIG_PACKAGE_samba', 'CONFIG_PACKAGE_docker', 'CONFIG_PACKAGE_containerd',
    'CONFIG_PACKAGE_qbittorrent', 'CONFIG_PACKAGE_transmission',
    'CONFIG_PACKAGE_aria2', 'CONFIG_PACKAGE_netdata', 'CONFIG_PACKAGE_smartmontools',
    'CONFIG_PACKAGE_avahi', 'CONFIG_PACKAGE_minidlna', 'CONFIG_PACKAGE_adblock',
    'CONFIG_PACKAGE_banip', 'CONFIG_PACKAGE_nginx', 'CONFIG_PACKAGE_uhttpd',
    'CONFIG_PACKAGE_vsftpd', 'CONFIG_PACKAGE_ttyd', 'CONFIG_PACKAGE_sqm',
    'CONFIG_PACKAGE_stubby', 'CONFIG_PACKAGE_https-dns-proxy',
    'CONFIG_PACKAGE_luci-app-prism',

)

out = []
for ln in lines:
    m = re.match(r'^(CONFIG_PACKAGE_[A-Za-z0-9_.+-]+)=y$', ln)
    if m and any(m.group(1).startswith(p) for p in DROP_PREFIX):
        out.append('# %s is not set' % m.group(1))
    else:
        out.append(ln)

# Force the initramfs on for this one build.
seen = False
for i, ln in enumerate(out):
    if ln.startswith('CONFIG_TARGET_ROOTFS_INITRAMFS='):
        out[i] = 'CONFIG_TARGET_ROOTFS_INITRAMFS=y'
        seen = True
if not seen:
    out.append('CONFIG_TARGET_ROOTFS_INITRAMFS=y')

open(path, 'w').write('\n'.join(out))
print("== trimmed %d lines, INITRAMFS forced on" % len(lines))
PY

make defconfig >/dev/null 2>&1 || true

# ---------------------------------------------------------------------------
# 2) Build.  Only rootfs/FIT work is expected because the kernel is unchanged.
# ---------------------------------------------------------------------------
echo "== building minimal initramfs (this is the slow part) ..."
make -j"$(nproc)" || { echo "ERROR: build failed"; cp .config.main .config; exit 1; }

# ---------------------------------------------------------------------------
# 3) Archive the per-device ITBs (DTB differs per board, so one file each).
# ---------------------------------------------------------------------------
echo "== archiving"
count=0
for f in bin/targets/zte/zx279133/*-initramfs.itb; do
    [ -f "$f" ] || continue
    cp -f "$f" "$ARCHIVE/"
    printf '   %-70s %s\n' "$(basename "$f")" "$(stat -c%s "$f") bytes"
    count=$((count + 1))
done
[ "$count" -gt 0 ] || echo "WARNING: no initramfs.itb produced"

# The build above used the trimmed config, so every sysupgrade.bin in bin/ is a
# SLIM image: no luci-app-*, no passwall/python/...  Move them out of bin/ so
# nobody flashes one by accident (they are kept under $ARCHIVE/slim for study).
SLIM="$ARCHIVE/slim"
mkdir -p "$SLIM"
moved=0
for f in bin/targets/zte/zx279133/*-squashfs-sysupgrade.bin; do
    [ -f "$f" ] || continue
    mv -f "$f" "$SLIM/$(basename "$f" .bin)-slim.bin"
    moved=$((moved + 1))
done
[ "$moved" -eq 0 ] || echo "== moved $moved slim sysupgrade image(s) to $SLIM/"

# ---------------------------------------------------------------------------
# 4) Restore the real config and stop building initramfs on every release.
# ---------------------------------------------------------------------------
cp .config.main .config
sed -i 's/^CONFIG_TARGET_ROOTFS_INITRAMFS=y/# CONFIG_TARGET_ROOTFS_INITRAMFS is not set/' .config
make defconfig >/dev/null 2>&1 || true
rm -f .config.main

echo "== done: $count image(s) in $ARCHIVE"
echo "== main .config restored, CONFIG_TARGET_ROOTFS_INITRAMFS is now off"

# ---------------------------------------------------------------------------
# 5) Rebuild the real (full) release images, otherwise bin/ would keep the slim
#    sysupgrade that was just moved away.  Skip with NO_REBUILD=1 if you really
#    only want the rescue initramfs.
# ---------------------------------------------------------------------------
if [ "${NO_REBUILD:-0}" = "1" ]; then
    echo "== NO_REBUILD=1: bin/ has no sysupgrade image, run 'make -j\$(nproc)' before flashing"
    exit 0
fi

echo "== rebuilding full release images (rootfs only, kernel unchanged) ..."
make -j"$(nproc)" || {
    echo "ERROR: full release rebuild failed; bin/ has NO sysupgrade image."
    echo "       Fix the build error and run: make -j\$(nproc)"
    exit 1
}
echo "== done: full release images in bin/targets/zte/zx279133/"
