#!/usr/bin/env bash
# Build the image from the pinned sources. Settings (environment):
#   WORK       source and build directory   (default: ./work)
#   JOBS       parallel jobs                (default: all cores)
#   DL_DIR     shared download directory    (optional)
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/sources.lock"
WORK=${WORK:-$repo/work}
JOBS=${JOBS:-$(nproc)}

if [ ! -d "$WORK/.git" ]; then
	# all commits (the image revision counts them), file contents only as needed
	git clone --no-checkout --filter=blob:none -b "$UPSTREAM_BRANCH" "$UPSTREAM_URL" "$WORK"
fi
cd "$WORK"
git cat-file -e "$UPSTREAM_COMMIT^{commit}" 2>/dev/null || git fetch origin "$UPSTREAM_BRANCH"
git checkout -f -q -B build "$UPSTREAM_COMMIT"
# getver.sh counts the revision against the tracked branch; without one it prints r0+N
git branch -q --set-upstream-to="origin/$UPSTREAM_BRANCH" build
for p in "$repo"/patches/*.patch; do
	[ -e "$p" ] || continue
	echo "applying ${p##*/}"
	git apply --index "$p"
done
if [ -n "${DL_DIR:-}" ] && [ ! -e dl ]; then ln -s "$DL_DIR" dl; fi

cp "$repo/feeds.lock" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a
cp "$repo/configs/ax53v2.config" .config
make defconfig

# defconfig silently drops what it cannot satisfy: stop if a built-in package went missing
missing=$(grep -E '^CONFIG_PACKAGE_.*=y$' "$repo/configs/ax53v2.config" | grep -vxFf .config || true)
[ -z "$missing" ] || { echo "dropped by defconfig:"; echo "$missing"; exit 1; } >&2

make download -j"$JOBS"
make -j"$JOBS" || { echo "parallel build failed, repeating with one job" >&2; make -j1 V=s; }
echo BUILD-OK
