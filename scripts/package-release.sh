#!/usr/bin/env bash
# Collect the release files of a finished build: package-release.sh <tag>
set -euo pipefail
tag=${1:?usage: package-release.sh <tag>}
repo=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-$repo/work}
out=${OUT:-$repo/out/$tag}
bin=$WORK/bin/targets/qualcommax/ipq50xx
name=openwrt-qualcommax-ipq50xx-tplink_archer-ax53-v2

(cd "$bin" && sha256sum --quiet -c sha256sums)
mkdir -p "$out"
cp "$bin/$name-initramfs-uImage.itb" "$bin/$name-squashfs-sysupgrade.bin" \
	"$bin/config.buildinfo" "$bin/feeds.buildinfo" "$bin/version.buildinfo" "$out/"

# The build's own manifest leaves out the device packages (switch driver, WiFi firmware and
# board file), so list what is really inside the sysupgrade image.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -C "$tmp" -xf "$out/$name-squashfs-sysupgrade.bin"
"$WORK/staging_dir/host/bin/unsquashfs4" -no-xattrs -d "$tmp/rootfs" "$tmp"/sysupgrade-*/root lib/apk/db/installed etc/openwrt_release >/dev/null
grep -qF "'$(cat "$bin/version.buildinfo")'" "$tmp/rootfs/etc/openwrt_release" ||
	{ echo "image revision differs from version.buildinfo: run make package/base-files/clean and build again" >&2; exit 1; }
sed -n 's/^P://p; s/^V:/- /p' "$tmp/rootfs/lib/apk/db/installed" | paste -d' ' - - | LC_ALL=C sort >"$out/packages.manifest"
for p in kmod-dsa-rtl8365mb ath11k-firmware-ipq5018-qcn6122 ipq-wifi-tplink_archer-ax53-v2 \
	kmod-ath11k-ahb kmod-qca-nss-drv kmod-qca-nss-ecm nss-firmware-ipq50xx; do
	grep -q "^$p - " "$out/packages.manifest" || { echo "image lacks $p" >&2; exit 1; }
done
tar -C "$bin" -czf "$out/kernel-modules.tar.gz" packages
(cd "$out" && rm -f sha256sums && sha256sum -- * >/tmp/sums.$$ && mv /tmp/sums.$$ sha256sums)
. "$repo/sources.lock"
kernel=$(sed -n 's/^kernel - \([0-9.]*\).*/\1/p' "$out/packages.manifest")
cat >"$out/../$tag-notes.md" <<N
TP-Link Archer AX53 v2, OpenWrt with NSS offload.

- Revision: $(cat "$bin/version.buildinfo"), kernel $kernel
- Source: ${UPSTREAM_URL%.git} at $UPSTREAM_COMMIT
- Exact feeds and configuration: \`feeds.buildinfo\`, \`config.buildinfo\`
- Packages: \`packages.manifest\`

Check \`sha256sums\` before flashing. Upgrading, going back and hardware notes are in the
[install guide](https://github.com/tribhoon/openwrt-ax53-v2/blob/main/docs/install.md).

N
sed -n '/^## First install/,/^## Going back/p' "$repo/docs/install.md" | sed '$d' >>"$out/../$tag-notes.md"
ls -l "$out"
