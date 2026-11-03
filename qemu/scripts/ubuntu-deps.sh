#!/bin/bash
# ubuntu-deps.sh - point apt at a fast mirror and install every host dependency
# the a7c2-qemu checks require. Run as root inside the Ubuntu-24.04 distro.
set -uo pipefail

LOG=/tmp/ubuntu-deps.log
exec > >(tee -a "$LOG") 2>&1

echo "=== 1. apt sources -> USTC mirror ==="
mkdir -p /etc/apt/backup
if [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then
  cp -n /etc/apt/sources.list.d/ubuntu.sources /etc/apt/backup/ubuntu.sources.orig 2>/dev/null || true
  sed -i 's|http://archive.ubuntu.com/ubuntu|https://mirrors.ustc.edu.cn/ubuntu|g; s|http://security.ubuntu.com/ubuntu|https://mirrors.ustc.edu.cn/ubuntu|g; s|http://cn.archive.ubuntu.com/ubuntu|https://mirrors.ustc.edu.cn/ubuntu|g' /etc/apt/sources.list.d/ubuntu.sources
  grep -E '^URIs' /etc/apt/sources.list.d/ubuntu.sources | sort -u
fi

echo "=== 2. apt update ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update

echo "=== 3. apt install ==="
apt-get install -y --no-install-recommends \
  build-essential ninja-build meson pkg-config flex bison \
  python3 python3-venv python3-pip python3-gi python3-gi-cairo \
  gir1.2-gtk-3.0 libgtk-3-dev libsdl2-dev libpixman-1-dev libglib2.0-dev \
  libseccomp-dev libfdt-dev device-tree-compiler clang lld llvm \
  e2fsprogs dosfstools cpio bubblewrap patch git curl xz-utils \
  gcc-aarch64-linux-gnu libc6-dev-arm64-cross \
  python3-pil python3-pycryptodome xvfb
rc=$?
echo "apt-get install exit=$rc"

echo "=== 4. versions ==="
python3 --version
clang --version | head -1
ld.lld --version | head -1
meson --version
ninja --version
bwrap --version
patch --version | head -1
git --version
aarch64-linux-gnu-gcc --version | head -1
echo "DONE rc=$rc"
