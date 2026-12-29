# OpenWrt with NSS offload for the TP-Link Archer AX53 v2

Build recipe and releases for one router. The source lives in
[kuncy7/openwrt-nss-edma](https://github.com/kuncy7/openwrt-nss-edma); this
repository only pins a commit of it, adds a package selection and publishes the
images. Fixes to the source belong upstream.

**This is only for hardware version 2** (IPQ5018, 256 MB RAM). It is an
unofficial build, not supported by OpenWrt or TP-Link.

## What is in the image

- NSS offload for wired and Wi-Fi traffic, NSS firmware 12.2
- SQM with fq_codel in the NSS firmware (`nss-edma.qos`), off until you set it up
- LuCI with the firewall, SQM, NSS and package manager pages
- keepalived with IPVS, https-dns-proxy, zram swap (zstd)
- htop, tcpdump, ethtool, iperf3

## Files in a release

| File | Use |
|---|---|
| `...-squashfs-sysupgrade.bin` | Upgrade a router that already runs OpenWrt |
| `...-initramfs-uImage.itb` | First install: runs from RAM, started over TFTP |
| `kernel-modules.tar.gz` | Packages of the same build; modules from other builds do not fit this kernel |
| `*.buildinfo`, `packages.manifest`, `sha256sums` | What was built, and checksums |

Releases are named `ax53v2-YYYY.MM.DD`. A **pre-release** was built automatically
and has not been run on a router yet.

See [docs/install.md](docs/install.md) for installing, upgrading and going back.

## Building

On Linux with the
[OpenWrt build dependencies](https://openwrt.org/docs/guide-developer/toolchain/install-buildsystem):

```sh
scripts/update-lock.sh               # optional: move to the newest sources
scripts/build.sh                     # builds in ./work
scripts/package-release.sh ax53v2-2026.12.29   # collects files in ./out
```

| Path | Content |
|---|---|
| `sources.lock`, `feeds.lock` | Exact upstream and feed commits |
| `configs/ax53v2.config` | Package selection and options |
| `patches/` | Local patches, applied in name order. Empty when upstream has everything |

## License

The build scripts follow OpenWrt's license, GPL-2.0. The images contain
third-party firmware under its own terms.
