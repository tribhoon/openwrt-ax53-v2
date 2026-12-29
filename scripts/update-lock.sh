#!/usr/bin/env bash
# Pin the newest upstream commit and the newest commit of every feed.
set -euo pipefail
cd "$(dirname "$0")/.."
. ./sources.lock
head_of() { git ls-remote --exit-code "$1" "$2" | head -n1 | cut -f1; }

commit=$(head_of "$UPSTREAM_URL" "refs/heads/$UPSTREAM_BRANCH")
raw=${UPSTREAM_URL%.git}; raw=${raw/github.com/raw.githubusercontent.com}
feeds=$(curl -fsSL "$raw/$commit/feeds.conf.default")

tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
while read -r type name src _; do
	[[ $type == src-git* ]] || continue
	url=${src%%[;^]*}
	case $src in
	*^*) sha=${src#*^} ;;
	*\;*) sha=$(head_of "$url" "refs/heads/${src#*;}") ;;
	*) sha=$(head_of "$url" HEAD) ;;
	esac
	echo "src-git $name $url^$sha"
done <<<"$feeds" >"$tmp"
[ -s "$tmp" ] || { echo "no feeds found" >&2; exit 1; }

cat "$tmp" >feeds.lock
sed -i "s/^UPSTREAM_COMMIT=.*/UPSTREAM_COMMIT=$commit/" sources.lock
cat sources.lock feeds.lock
