# fx30-qemu 打包（2026-10-28 存档）

一套**相机固件在 QEMU 里运行**的方案。这套东西是把
[a7c2-qemu](https://github.com/chocotan/a7c2-qemu)（Sony A7C II / ILCE-7CM2 固件引导实验）
在 **Windows 11 + WSL2 + Ubuntu 24.04** 上跑通的完整产物：源码、我们写的全部脚本、文档、截图和日志。

> **不包含 Sony 固件。** `BODYDATA.DAT` 需要你自己的 ILCE-7CM2 2.01 ALLLANG
> （1,139,929,560 字节，sha256 `eb4943e6099754d64deaef5047942e9bfe258f232d0b7bc39fa23b3cd10e1e31`），
> 放到 `code/incoming/bodydata/BODYDATA.DAT`。

---

## 仓库里有什么 / 没有什么

本仓库只收录**源码、补丁、脚本、文档与许可证**。两个大文件因为超出 GitHub 单文件 100 MB 限制，
按项目自身的分发政策外置：

| 内容 | 是否在仓库内 | 获取方式 |
|---|---|---|
| QEMU 11.1.2 完整归档（141,815,216 B） | ❌ 外置 | 自行下载 <https://download.qemu.org/qemu-11.1.2.tar.xz><br>sha256 `731b5681e4bb18be313231579b8efd0296c5b015fa36dc533874b639ba838016` |
| 预编译 `qemu-system-aarch64`（108 MB） | ❌ 外置 | 从本仓库 Releases 下载，或按路径 B 自行编译 |
| 预编译 `qemu-aarch64`（37 MB） | ❌ 外置 | 同上 |
| 预编译 `dtc`（404 KB） | ❌ 外置 | 由 `code/source/dtc/` 源码树自行编译，或用发行版的 `device-tree-compiler` 包 |
| 预编译 `libfdt.so.1` | ✅ 收录 | 直接可用 |
| Sony `BODYDATA.DAT` | ❌ 永不收录 | 需自备（见上） |

理由不只是体积：QEMU 归档属于第三方 GPL-2.0 原版发行物，重分发没有必要，
让使用者从官方地址取原件反而能让 `SHA-256` 校验链更清楚。

---

## 目录结构

```
code/                 仓库源码（无 .git、无 runtime、无编译中间产物）
  source/qemu-sony-native.patch      Sony 虚拟板/输入/timer 修改
  source/qemu-sony-usb.patch         sysbus xHCI 补丁
  source/manifest.json               常量绑定 patch 与逐文件 before/after
  source/dtc/                        DTC 源码树
  source/licenses/                   QEMU GPL-2.0 / libfdt BSD 等许可证原文
  tools/                             check-source.py / check-host.sh
  runtime/analysis/                  QEMU 板级脚本与固件资产脚本

prebuilt/             预编译产物（部分外置，见上表）
  sources/qemu-tools/usr/lib/libfdt.so.1
  build-programs.sha256              上述文件的哈希清单

scripts/              我们写的全部工具（85 个）
docs/                 安装指北、issue 草稿、STATUS
shots/                运行截图（首设流程、菜单、错误页）
logs/                 相机 USB 诊断日志、实验 diff
```

---

## 两条使用路径

### A. 用预编译产物（约 5 分钟）

```bash
# 1) 把 code/ 放到 Linux 里的一个目录，例如 ~/fx30-qemu
cp -a code ~/fx30-qemu && cd ~/fx30-qemu

# 2) 放固件
mkdir -p incoming/bodydata && cp /path/to/BODYDATA.DAT incoming/bodydata/

# 3) 从本仓库 Releases 下载两个预编译二进制，填好 runtime/sources
mkdir -p runtime/sources/qemu-11.1.2/build-sony-ui runtime/sources/qemu-11.1.2/build-user
cp /path/to/qemu-system-aarch64 runtime/sources/qemu-11.1.2/build-sony-ui/
cp /path/to/qemu-aarch64        runtime/sources/qemu-11.1.2/build-user/
cp -a ../prebuilt/sources/qemu-tools runtime/sources/
cp ../prebuilt/build-programs.sha256 source/

# 4) 准备资产 + 启动
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT
```

### B. 从源码完整编译（30–40 分钟）

```bash
# 0) 先下 QEMU 归档放到 vendor 目录（见上表）
mkdir -p code/source/vendor
# 把 qemu-11.1.2.tar.xz 放进去

cd ~/fx30-qemu
python3 tools/check-source.py          # OFFLINE_SOURCE_AND_BOTH_PATCH_IDENTITIES_PASS
./tools/check-host.sh                  # HOST_DEPENDENCIES_FOUND
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only
./build-qemu.sh
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT
```

依赖与踩坑详见 `docs/fx30-qemu-安装指北.md`，重点两条：

1. **必须补** `sudo ln -sfn x86_64-linux-gnu/ld-linux-x86-64.so.2 /usr/lib/ld-linux-x86-64.so.2`
   （否则 `build-qemu.sh` 在冒烟测试处报 `bwrap: execvp /qemu`，启动时也会失败）
2. **WSL 内存给到 22GB**（guest 要 `-m 20480`，给正好 20GB 会让整个 WSL 被 balloon 重置）

---

## 已知状态（2026-10-28 实测）

| 环节 | 状态 |
|---|---|
| 编译 | ✅ 完成，产物哈希与 `build-programs.sha256` 一致 |
| `check-source.py` / `check-host.sh` | ✅ 通过 |
| `--prepare-only` | ✅ `BODYDATA_PREPARED ILCE-7CM2 2.01 ALLLANG` |
| 启动、出画面 | ✅ 640×480 原厂画面，可操作菜单 |
| 首设 | ⚠️ 走到日期/时间界面必进「系统出错」，三条出口全失败 |
| 驱动模式选项数 | ❌ 因上一行阻塞，未取得 |

日期界面的完整复现与证据见 `docs/issue-日期界面必炸.md`。

---

## 许可证

顶层 [LICENSE](code/LICENSE) 是项目自行编写代码和文档的 **MIT** 许可证，**不覆盖**第三方内容：

- **QEMU 及其修改补丁**：GPL-2.0，见 `code/source/licenses/QEMU-GPL-2.0.txt`
- **DTC / libfdt**：GPL 与 BSD-2-Clause 双许可
- **fwtool SDK**：ma1co MIT
- **Sony 固件与派生资产**：原权利人所有，不在本仓库内，也不按 MIT 授权

完整边界见 [code/THIRD-PARTY.md](code/THIRD-PARTY.md)，逐文件来源见
[code/SOURCE-ORIGINS.json](code/SOURCE-ORIGINS.json) 与 [code/SOURCES.md](code/SOURCES.md)。
本项目与 Sony 无关，不包含任何 Sony 固件或反编译代码。

---

## scripts/ 里的关键脚本

| 脚本 | 用途 |
|---|---|
| `ubuntu-setup.sh` | Ubuntu 侧一键装依赖 + 校验 + 准备 |
| `repair-wsl.ps1` / `install-wsl.bat` | Windows 侧 WSL 组件修复/安装 |
| `download-iso.ps1` | 分段并发、可续传的下载器（Windows） |
| `check-camera-usb.ps1` | 检测 Sony 相机是否被 Windows 枚举 |
| `watch-camera-reboot.ps1` | 记录相机 USB 反复重枚举的时间戳 |
| `camera-diagnose.ps1` | 上述两者合一 + 判定 |
| `ui.sh` / `keypress.sh` / `press.sh` | 在 WSL 里对相机窗口做坐标点击与截图 |
| `timer-exp.sh` / `revert-timer.sh` | 定时器基数的 A/B 实验与回退 |

---

## 附带的一条硬件结论（与 QEMU 无关，但同批测得）

一台 FX30 黑屏重启时的实测：USB 能枚举为 `VID_054C / PID_0D68`（HID，驱动 OK），
每次维持约 2.4 秒即断开、约 6.5 秒后重枚举，**周期稳定 8.8 秒**（150 秒内 20 轮）。
判断为启动循环，不是主控完全坏死。原始时间戳在 `logs/`。
