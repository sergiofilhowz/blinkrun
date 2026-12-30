#!/bin/bash
# Makes dist/, what a release has: the program of a commit, its notices and the checksums.
#   tools/dist.sh [commit]        wants Docker and Kova; KOVA is its folder
# It is built in AlmaLinux 9, whose glibc 2.34 is the oldest one that Kova runs on, so it runs there and on all that is newer: Ubuntu
# 22.04, Debian 12, RHEL 9, Amazon Linux 2023. The same commit gives the same bytes.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); commit=${1:-HEAD}; name=blinkrun-linux-x86_64
KOVA=${KOVA:-$(dirname "$(readlink -f "$(command -v kova)")")}
work=$(mktemp -d /var/tmp/blinkrun-dist.XXXXXX); trap 'rm -rf "$work"' EXIT
mkdir "$work/src" "$work/$name"; git -C "$root" archive "$commit" | tar x -C "$work/src"
image=$(docker build -q - <<'D'
FROM almalinux:9
RUN dnf install -y -q gcc-toolset-15-gcc gcc-toolset-15-binutils && dnf clean all
ENV PATH=/opt/rh/gcc-toolset-15/root/usr/bin:/usr/bin:/bin HOME=/tmp
D
)
docker run --rm --init --network none -u "$(id -u):$(id -g)" -v "$KOVA:/kova:ro" -v "$work/src:/blinkrun" -w /blinkrun "$image" /kova/kova build --release
cp "$work/src/kova-out/release/blinkrun" "$root/LICENSE" "$root/THIRD_PARTY_NOTICES.md" "$work/$name/"
newest=$(objdump -T "$work/$name/blinkrun" | grep -oE 'GLIBC_[0-9.]+' | sort -Vu | tail -1)
[ "$newest" = GLIBC_2.34 ] || { echo "The program wants $newest, install.sh promises 2.34" >&2; exit 1; }
mkdir -p "$root/dist"; cd "$root/dist"
tar c -C "$work/$name" --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$(git -C "$root" log -1 --format=%ct "$commit")" blinkrun LICENSE THIRD_PARTY_NOTICES.md | gzip -9n > "$name.tar.gz"
sha256sum "$name.tar.gz" > SHA256SUMS
"$work/$name/blinkrun" --version; ls -l "$name.tar.gz"; cat SHA256SUMS
