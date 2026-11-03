#!/usr/bin/env bash
# ubuntu-setup.sh — 在 WSL Ubuntu 24.04 里完成 a7c2-qemu 的依赖安装、源码校验与资产准备。
# 用法: bash ubuntu-setup.sh
set -euo pipefail

WIN="//wsl.localhost/../mnt/c"
WS="/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace"
STAGE="$WS/staging"
TARBALL="$STAGE/qemu-11.1.2.tar.xz"
BODYDATA="/mnt/c/Users/Administrator/Downloads/a7c2.DAT"
PROJECT="$HOME/a7c2-qemu"

say() { printf '\n=== %s ===\n' "$*"; }

# 1. 依赖 -----------------------------------------------------------------
say 'apt update + 安装依赖'
sudo apt update
sudo apt install -y \
  build-essential ninja-build meson pkg-config flex bison \
  python3 python3-venv python3-pip python3-gi python3-gi-cairo \
  gir1.2-gtk-3.0 libgtk-3-dev libsdl2-dev libpixman-1-dev libglib2.0-dev \
  libseccomp-dev libfdt-dev device-tree-compiler clang lld llvm \
  e2fsprogs dosfstools cpio bubblewrap patch git curl xz-utils \
  gcc-aarch64-linux-gnu libc6-dev-arm64-cross \
  python3-pil python3-pycryptodome xvfb

# 2. 项目 -----------------------------------------------------------------
say '克隆项目'
if [[ ! -d "$PROJECT/.git" ]]; then
  git clone https://github.com/chocotan/a7c2-qemu.git "$PROJECT"
fi
cd "$PROJECT"

# 3. QEMU 11.1.2 源码（复用 Windows 上已校验的那份）------------------------
say '放入 qemu-11.1.2.tar.xz 并校验'
mkdir -p source/vendor
if [[ -f "$TARBALL" ]]; then
  cp "$TARBALL" source/vendor/qemu-11.1.2.tar.xz
else
  curl -LOf https://download.qemu.org/qemu-11.1.2.tar.xz
  mv qemu-11.1.2.tar.xz source/vendor/
fi
SIZE=$(stat -c %s source/vendor/qemu-11.1.2.tar.xz)
SHA=$(sha256sum source/vendor/qemu-11.1.2.tar.xz | cut -d' ' -f1)
echo "size=$SIZE (期望 141815216)"
echo "sha256=$SHA"
[[ "$SIZE" == "141815216" ]] || { echo 'FAIL: 大小不符' >&2; exit 1; }
[[ "$SHA" == "731b5681e4bb18be313231579b8efd0296c5b015fa36dc533874b639ba838016" ]] \
  || { echo 'FAIL: SHA256 不符' >&2; exit 1; }

# 4. 自检 -----------------------------------------------------------------
say 'python3 tools/check-source.py'
python3 tools/check-source.py

say './tools/check-host.sh'
./tools/check-host.sh

# 5. 24GB 机器的内存参数 ---------------------------------------------------
say 'memory_config 24576 -> 19456'
sed -i 's/memory_config=24576/memory_config=19456/' runtime/analysis/qemu-kernel-probe.sh
grep -n 'memory_config' runtime/analysis/qemu-kernel-probe.sh

# 6. 固件资产 -------------------------------------------------------------
say '放置 BODYDATA.DAT 并准备资产'
mkdir -p incoming/bodydata
cp "$BODYDATA" incoming/bodydata/BODYDATA.DAT
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only

# 7. 回报 ---------------------------------------------------------------
say 'free -h'
free -h
say 'nproc'
nproc
say 'df -h /'
df -h /
