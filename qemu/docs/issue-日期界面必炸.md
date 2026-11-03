# A7C2 2.01：日期/时间界面按 OK 或 MENU 必进「系统出错」（干净克隆 + pin 二进制可稳定复现）

## 环境

- Windows 11 26H2（26300.9711）+ WSL 3.0.3（内核 6.18.54.1-1）+ Ubuntu 24.04 LTS
- WSL `.wslconfig`：`memory=22GB / swap=16GB / processors=8`（宿主 24GB）
- 仓库：`git clone --depth 1 https://github.com/chocotan/a7c2-qemu.git`，全新目录
- QEMU：`qemu-11.1.2.tar.xz` 141,815,216 B，
  sha256 `731b5681e4bb18be313231579b8efd0296c5b015fa36dc533874b639ba838016`；
  安装的 `qemu-system-aarch64` 与 `source/build-programs.sha256` 一致
  （`da21674773fdecfa…`，113,753,928 B）
- 固件：本人购买的 ILCE-7CM2 2.01 ALLLANG，1,139,929,560 B，
  sha256 `eb4943e6099754d64deaef5047942e9bfe258f232d0b7bc39fa23b3cd10e1e31`

自检：`check-source.py` → `OFFLINE_SOURCE_AND_BOTH_PATCH_IDENTITIES_PASS`；
`check-host.sh` → `HOST_DEPENDENCIES_FOUND`；
`--prepare-only` → `BODYDATA_PREPARED ILCE-7CM2 2.01 ALLLANG`。

## 复现

```bash
git clone --depth 1 https://github.com/chocotan/a7c2-qemu.git a7c2-clean
cd a7c2-clean
cp /path/BODYDATA.DAT incoming/bodydata/
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only
GDK_BACKEND=x11 ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT
```

首设：语言 → 无障碍 → 隐私 → Creators' App → 蓝牙取消 → **日期/时间**。

到达日期界面（`日期/时间` 标题 + `2023 - 01 - 01  0:00:00` + 底部 `12小时 / MENU 取消 / ●OK`）后：

- 按 **●OK** → 「系统出错」
- 按 **MENU（取消）** → 「系统出错」

两种都稳定复现；快照号会跳变（例如 `#18 → #21`、`#31`），之后画面固定为黑底白字「系统出错」，
VM 仍显示 `运行中`、快照号继续增长（说明进程没死，是固件进入了错误页）。

## 启动链里的播种顺序与结果（已核对）

```
 919: / # if insmod /usr/kmod/udate.ko && /simulation/seed-date-clock; then touch /tmp/date-clock.ready ...
 935: DATE_CLOCK_CALL op=2 transport=0 status=0
 938: DATE_CLOCK_CALL op=0 transport=0 status=0
 941: DATE_CLOCK_READY source=firmware-default date=2023-01-01T00:00:02 elapsed=2
 942: DATE_CLOCK_INIT_OK
1015: / # echo IM_LAUNCH_PID=$!
1016: IM_LAUNCH_PID=210
```

即：`udate.ko` 加载成功、`op=2 → op=3 → op=0`（BY_BOOT=4）流程走完、读回
`2023-01-01 00:00:00 → 00:00:02` 且计时推进校验通过，**全部发生在 app 启动之前**，
与 `BOOT-TROUBLESHOOTING.md` §11.1 描述的修复实现一致。

app 也确实启动了：

```
OBS CRYPT_LIB libInfraCrypt.so=ok
OBS APPLOG 94 B  Ib 094_main()
OBS APPLOG 94 Ii 03f_libosal_uipc.so ...
UDIF: cdev_ioctl() Line 100: uipc: warning ret = -1020
```

出错后 `/simulation/gui-model-export` 返回空模型（`GUI_MODEL_BEGIN` 紧跟 `GUI_MODEL_END`）。

## 已排除

| 假设 | 验证 | 结果 |
|---|---|---|
| guest 内存太小 | `-m 20480` 与 `-m 24576` 各跑一次 | 两者都进同一错误页 |
| 二进制被本地改动 | 与 `source/build-programs.sha256` 比对 | 逐字节一致（`da2167…`） |
| 实例/运行历史被写坏 | 删除 `camera-instances`、`menu-runs` 后重启 | 能回到语言页，但走到日期屏仍断言 |
| SD 卡镜像被写坏 | 全树搜 `*.img` / `card*` | 没有会话产生的卡镜像 |
| WSL 内存不足导致 Reset | `.wslconfig` 20GB → 22GB | 修掉了整机重置，断言仍在 |
| 定时器 32× 是原因 | 见下 | 不成立 |
| 提示框选「取消」可以跳过 | 在 `エリア/日付/時刻を設定してください` 上选 `キャンセル` | **同样进「系统出错」**，三条出口（提示框确定 / 提示框取消 / 编辑器退出）全部失败 |

日期这一屏实测的三条出口：

| 入口 | 操作 | 结果 |
|---|---|---|
| 提示框 `エリア/日付/時刻を設定してください` | `実行`（确定） | 进入编辑器，退出即出错 |
| 同一提示框 | `キャンセル`（取消） | **直接进「系统出错」**（快照 `#9 → #12`） |
| 编辑器 `日付/時間` | ●OK 或 MENU | 进「系统出错」 |

## 另一个实验（负面结果，供作者参考）

`hw/timer/sony_hwtimer.c` 的 `period_ns = 250LL << (control & 7)` 会让 guest 时钟相对墙钟约 30.8×。
把基数改为 `8000LL`（×32）、并把 `menu_live.py` 的
`wait_initial_model_commit(timeout=30)`、`serial_command(timeout=90)` 放宽到 300 之后：

- 编译、安装正常
- **VM 在 `IM_LAUNCH_PID` 之后直接退出**，没有 kernel panic、没有 `Entering exception monitor`，
  也没有出现预期的 ~150 秒慢启动
- GUI 报「VM 控制通道已关闭」

结论：定时器倍率与日期断言不是同一个问题；这条修正单独用会更不稳定。
（补充：回退源码后重编，产物哈希为 `2e31ebd2…`、113,753,984 B，与 pin 的
`da2167…`、113,753,928 B **不同**；把 pin 二进制拷回后同一目录又能回到语言页。
如果这里属于预期外的构建非确定性，也请提一句。）

## 想确认

1. §11.1 的修复在 2.01 ALLLANG + 干净导入下，是否还依赖别的条件？我们这边
   `DATE_CLOCK_INIT_OK`、顺序正确、读回合法且推进，但离开日期界面仍走
   `get_date_time_by_changing_current_area`（`appFw+0x2524f98`）的断言路径。
2. 有没有受支持的"跳过首设"入口？`docs/tech/08-settings.md` 提到跳过首设尚未完成，
   `camera-instances/default` 只恢复语言/日期格式，所以目前只能重走。
3. 日期界面里的 `12小时` 切换项是否也走同一断言路径？（我们没试，避免再次锁在错误页。）

## 一段无法解释的旧记录（已排除的解释写在括号里）

当天早些时候（约 16:00），同一台机器、同一份 pin 二进制（`da2167…`，`build-qemu.sh`
在 15:52 产出并写入 `build-programs.sha256`）、`-m 20480` 的条件下，
这套环境**曾经进到拍摄主界面并打开了菜单**（`J-FINE 14M / AF-S / 25p`，MENU 显示 `2/57`）。

- 已排除"当时用的是另一份二进制"：16:00 之前没有做过任何重编译，产物就是 `da2167…`。
  （遗憾：那几次的 `menu-runs/*/runtime-manifest.json` 在我排查时被清掉了，无法出示。）
- 已排除"提示框取消可以跳过"：见上表，取消同样出错。

所以那次成功目前无法归因。一个可能的方向是：当时 `runtime/analysis/camera-instances/default/`
里已经存在前几次运行留下的实例状态，使首设没有走到这个提示框；该目录在排查过程中被删除，
没有备份。如果这个方向成立，那么"预置一个已配置的实例"也许能跳过此屏——但
`docs/tech/08-settings.md` 说明跳过首设尚未完成，所以这里只是提出，不是结论。
