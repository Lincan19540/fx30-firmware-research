# a7c2-qemu 安装与编译指北

> 面向另一位开发者的可复现步骤。基于 2026-10-27 在一台 Windows 11 + WSL2 上的完整实践整理，
> 包含所有实际踩到的坑与解决办法。仓库：https://github.com/chocotan/a7c2-qemu

---

## 0. 结论先行：需要什么

| 项 | 要求 | 说明 |
|---|---|---|
| 宿主 | Linux x86_64 | 本指南用 Windows 11 + WSL2（Ubuntu 24.04），已验证可行 |
| 内存 | 24 GB 够用，建议 32 GB | guest 需要 `-m 20480`；WSL 必须给到 **22 GB** 以上，否则整机被 balloon 重置 |
| 磁盘 | 30 GB 空余 | QEMU 源码 1 GB + 编译产物 + 固件缓存 + 构建树，实测约 15 GB |
| 桌面 | X11 / XWayland | WSLg 自带；若要在 WSL 里截图，见 §6 的 `GDK_BACKEND=x11` |
| 固件 | 自备 ILCE-7CM2 **2.01 ALLLANG** `BODYDATA.DAT` | 仓库不分发；只认这一个版本 |

整条链路约 60–90 分钟，其中编译 30–40 分钟。

---

## 1. Windows 侧：WSL2 + Ubuntu 24.04

### 1.1 装 WSL2

管理员 PowerShell：

```powershell
wsl --install
```

重启后确认：

```powershell
wsl --version      # 需要 2.x 以上（WSL 3.0.3 实测可用）
wsl -l -v
```

> **坑 1**：`wsl --install -d Ubuntu-24.04` 在 2026 年的在线目录里已经**没有 24.04**
> （只剩 `Ubuntu` 和 `Ubuntu-26.04`）。若如此，用官方 rootfs 导入：

```powershell
# 官方 Ubuntu 24.04 WSL rootfs（注意路径是 releases/24.04/current，旧的 wsl/noble/current 已 404）
$url = 'https://cloud-images.ubuntu.com/wsl/releases/24.04/current/ubuntu-noble-wsl-amd64-wsl.rootfs.tar.gz'
Invoke-WebRequest $url -OutFile "$env:TEMP\ubuntu-noble.tar.gz"
wsl --import Ubuntu-24.04 C:\WSL\Ubuntu-24.04 "$env:TEMP\ubuntu-noble.tar.gz" --version 2
```

导入方式默认 root 登录，需要自己建账号：

```bash
useradd -m -s /bin/bash -G sudo <username>
printf '[boot]\nsystemd=true\n\n[user]\ndefault=<username>\n' > /etc/wsl.conf
wsl --terminate Ubuntu-24.04    # 在 Windows 侧执行，使默认用户生效
```

### 1.2 WSL 内存配置（**必须做，否则会"随机死机"**）

`%USERPROFILE%\.wslconfig`：

```ini
[wsl2]
memory=22GB
swap=16GB
processors=8
```

改完 `wsl --shutdown` 再进。

> **坑 2**：guest 要 `-m 20480`（20 GiB）。如果给 WSL 的总内存正好是 20GB，
> Linux 自己一点余量都没有，一旦 guest 多碰几页内存，`hv_balloon` 顶到上限，
> **整个 WSL 虚拟机被重置**——表现是 `camera_ui`、QEMU、guest 全部瞬间消失，
> 既没有固件断言也没有 Python 报错，`uptime` 显示"刚开机"。
> 24 GB 宿主给 22 GB 是实测可用的配置（WSL 内可见 21 GiB）。

---

## 2. Ubuntu 侧：依赖

```bash
sudo apt update && sudo apt install -y \
  build-essential ninja-build meson pkg-config flex bison \
  python3 python3-venv python3-pip python3-gi python3-gi-cairo \
  gir1.2-gtk-3.0 libgtk-3-dev libsdl2-dev libpixman-1-dev libglib2.0-dev \
  libseccomp-dev libfdt-dev device-tree-compiler clang lld llvm \
  e2fsprogs dosfstools cpio bubblewrap patch git curl xz-utils \
  gcc-aarch64-linux-gnu libc6-dev-arm64-cross \
  python3-pil python3-pycryptodome xvfb
```

要在 WSL 里截图，另装：

```bash
sudo apt install -y x11-apps x11-utils xdotool imagemagick
```

> **提示**：国内网络建议换 apt 源（实测中科大 1.1 MB/s，官方源仅 98 KB/s）：
> 把 `/etc/apt/sources.list.d/ubuntu.sources` 里的
> `http://archive.ubuntu.com/ubuntu` 替换为 `https://mirrors.ustc.edu.cn/ubuntu`。

Python 必须 **3.12+**（Ubuntu 24.04 自带 3.12.3，符合）。

---

## 3. 项目与源码

```bash
git clone https://github.com/chocotan/a7c2-qemu.git
cd a7c2-qemu

# QEMU 11.1.2，仓库不分发，必须自己下
curl -LO https://download.qemu.org/qemu-11.1.2.tar.xz
ls -l qemu-11.1.2.tar.xz
# 必须正好 141,815,216 字节
sha256sum qemu-11.1.2.tar.xz
# 必须等于 731b5681e4bb18be313231579b8efd0296c5b015fa36dc533874b639ba838016
mv qemu-11.1.2.tar.xz source/vendor/
```

**不要换 QEMU 版本**：仓库补丁只对 11.1.2 成立，`manifest.json` 里锁死了哈希。

固件放到 `incoming/bodydata/BODYDATA.DAT`（或启动时用 `--bodydata` 指定）。

---

## 4. 三道自检（都通过再编译）

```bash
python3 tools/check-source.py
# 期望最后一行：OFFLINE_SOURCE_AND_BOTH_PATCH_IDENTITIES_PASS

./tools/check-host.sh
# 期望：HOST_IMPORTS_PASS
#       HOST_DEPENDENCIES_FOUND (namespace permissions and desktop still require runtime validation)

./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only
# 期望最后一行：BODYDATA_PREPARED ILCE-7CM2 2.01 ALLLANG
```

`--prepare-only` 会解密固件、校验 1291 项资产、装语言字体、生成 initramfs。首次约 3–5 分钟。

---

## 5. 编译 QEMU

```bash
./build-qemu.sh          # 8 核约 30–40 分钟
```

它做四件事：校验归档与两处补丁 → 解包到 `source/build/qemu-XXXXXX` → 在 bwrap 隔离环境里
`configure + ninja -j8` → 跑冒烟测试并安装到 `runtime/sources/`，最后写
`source/build-programs.sha256`。

### 5.1 已知失败：`bwrap: execvp /qemu: No such file or directory`

编译本身会成功（能看到 `Linking target qemu-system-aarch64`），但后面的冒烟测试
`test-qemu-native-input.py` 会用 bwrap 把二进制绑到 `/qemu` 再执行，而 bwrap 用
`--symlink usr/lib /lib64` 构造根目录。Ubuntu 上 `/lib64/ld-linux-x86-64.so.2`
实际链到 `../lib/x86_64-linux-gnu/`，在这个沙箱里解析不到 → 动态加载器找不到 → ENOENT。

**修复（一次即可，不改仓库）**：

```bash
sudo ln -sfn x86_64-linux-gnu/ld-linux-x86-64.so.2 /usr/lib/ld-linux-x86-64.so.2
```

同样的 `--symlink usr/lib /lib64` 也出现在 `runtime/analysis/qemu-kernel-probe.sh:340`，
所以**运行期也需要这个软链**，否则启动同样报 `execvp`。

### 5.2 如果脚本已经在冒烟测试处中止

编译产物还在 `source/build/qemu-*/build/`，补完软链后可以只补跑测试与安装，不必重编译：

```bash
STAGE=$(ls -d source/build/qemu-*/)
QEMU_TEST_BINARY="$STAGE/build/qemu-system-aarch64" \
  python3 -B runtime/analysis/test-qemu-native-input.py     # 期望 QEMU_NATIVE_INPUT_PASS
"$STAGE/build/qemu-system-aarch64" -display help | grep -x gtk   # 期望输出 gtk
```

安装部分照 `build-qemu.sh` 第 114–131 行执行即可。

### 5.3 验收

```bash
sha256sum --check source/build-programs.sha256     # 5 个文件全部 OK
```

---

## 6. 启动

```bash
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT
```

- 正常情况弹出一个相机外观的窗口（`α7C II · 单相机控制`）
- 状态栏显示 `运行中`、`640 x 480`
- 首设流程：语言 → 无障碍 → 隐私 → Creators' App → 蓝牙取消 → **日期/时间**

### 6.1 在 WSL 里截图（可自动化验证）

WSLg 下 GTK 默认走 Wayland，`xwd` 抓不到。必须强制 X11：

```bash
DISPLAY=:0 GDK_BACKEND=x11 ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT
WID=$(xdotool search --classname camera_ui | tail -1)
xwd -id "$WID" -silent | convert xwd:- shot.png
```

坐标点击用 `xdotool mousemove --window "$WID" X Y click 1`（窗口相对坐标，窗口移动也不会点偏）。

---

## 7. 已知坑与边界（实测）

| 现象 | 原因 | 处理 |
|---|---|---|
| `-m 19456` 启动即 `Kernel panic`（`paging_init` 里 `synchronous external abort`） | DTB 的 `memrsv=0xCFC00000@0x430400000` 上界是 `0x4FFF00000` | **`20480` 是能覆盖它的最小值**；`24576` 也可以，只是稀疏映射，RSS 实测仅 3.5 GB |
| `-append` 不生效，日志报 `invalid cmdline override @ 0x400001000. Using default cmdline.` | 原厂内核走 DTB `/chosen/bootargs`，不认 QEMU `-append` | 这是预期行为，启动参数由 `qemu-kernel-probe.sh` 改写 DTB |
| 日志里 guest 时间跑得比墙钟快约 30× | `hw/timer/sony_hwtimer.c` 的 `period_ns = 250LL << (control & 7)` | 改成 `8000LL` 可让倍率回到 ~1.0，但启动会从数秒变成约 150 秒，可能超出宿主等待上限；**不建议单独改** |
| 日期/时间界面必然「系统出错」 | 原日期服务数据为零 → `get_date_time_by_changing_current_area`（`appFw+0x2524f98`）断言 | **这是当前未解决的阻塞**：提示框「确定 / 取消」、编辑器「OK / MENU」三条出口都失败，详见 issue |
| 出错后重启仍「系统出错」 | 固件进入 `Exception>` 后的状态 | 清运行时目录后重启：`rm -rf runtime/analysis/{camera-instances,menu-runs}` |
| 编译后二进制哈希与 `build-programs.sha256` 不同 | 同一份源码重编可能产生 56 字节差异（构建非确定性） | 需要严格一致时用原始产物；排查时先核对哈希再下结论 |

---

## 8. 验收清单

- [ ] `wsl --version` ≥ 2.x，`.wslconfig` 为 22 GB
- [ ] `check-source.py` → `OFFLINE_SOURCE_AND_BOTH_PATCH_IDENTITIES_PASS`
- [ ] `check-host.sh` → `HOST_DEPENDENCIES_FOUND`
- [ ] `--prepare-only` → `BODYDATA_PREPARED ILCE-7CM2 2.01 ALLLANG`
- [ ] `build-qemu.sh` 完成，`sha256sum --check source/build-programs.sha256` 全 OK
- [ ] `./start.sh` 出现相机窗口，状态栏 `运行中` / `640 x 480`
- [ ] 能走到首设语言页并能操作（日期屏是已知阻塞）

---

## 9. 一句话总结

**装 WSL、给够内存、按清单装依赖、pin 的 QEMU 源码、补一个 `/usr/lib` 的加载器软链，就能编译并跑出原厂画面。**
真正的门槛不在安装，而在固件启动链本身——日期/时间这一屏目前无解，其余环节可用。
