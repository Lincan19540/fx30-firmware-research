# a7c2-qemu 环境搭建 — 进度交接

> 这个文件用于会话中断（尤其是 Windows 升级重启）后快速恢复上下文。
> 最后更新：2026-10-27

## 目标

在 Windows 上装 WSL2 + Ubuntu 24.04，把 [a7c2-qemu](https://github.com/chocotan/a7c2-qemu) 装到能编译、能准备固件资产：

```bash
python3 tools/check-source.py          # 期望 OFFLINE_SOURCE_AND_BOTH_PATCH_IDENTITIES_PASS
./tools/check-host.sh                  # 期望 HOST_DEPENDENCIES_FOUND
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only
                                       # 期望 BODYDATA_PREPARED ILCE-7CM2 2.01 ALLLANG
```

## 已完成并验证

| 项 | 结果 |
|---|---|
| 固件 `C:\Users\Administrator\Downloads\a7c2.DAT` | 1,139,929,560 字节；SHA-256 `eb4943e6099754d64deaef5047942e9bfe258f232d0b7bc39fa23b3cd10e1e31`，与仓库 `validation/README.md` 记录的官方输入哈希一致；容器 `DATV→PROV→UDID→FDAT→DEND` 结构完整，末块精确收尾于 EOF |
| QEMU 源码 `staging/qemu-11.1.2.tar.xz` | 141,815,216 字节；SHA-256 `731b5681e4bb18be313231579b8efd0296c5b015fa36dc533874b639ba838016`，与 `source/manifest.json` 的 `base_sha256` 一致 |
| 项目源码 `staging/repo/a7c2-qemu-main` | main 分支；`memory_config=24576` 仅出现在 `runtime/analysis/qemu-kernel-probe.sh:315` |
| `.wslconfig` | 已是 `memory=20GB / swap=16GB / processors=8` |
| 磁盘清理 | 已释放 10.55 GB（删除重复的 `穿越火线(2)` 9.77 GB + 百度网盘更新缓存 0.77 GB） |

## 阻塞根因

本机原为 **Windows 10 Pro 22H2 build 19045.6456**，WSL 相关组件被从镜像中**删除**（不是未启用）：

- `C:\Windows\System32\wsl.exe` 不存在，`wslapi.dll`、`vmcompute.exe` 均缺失
- `C:\Windows\servicing\Packages` 中匹配 `Subsystem|VirtualMachinePlatform|Hyper-V` 的包数量为 **0**
- `DISM /Get-FeatureInfo` 报 `0x800f080c`（未识别的功能名）
- `DISM /Cleanup-Image /ScanHealth` 与 `/RestoreHealth`（用 22H2 ISO 作源）均在 ~55% 处报 `0x80070002`

结论：ISO 无法补回被删除的功能定义，只能换掉整个系统组件。

## 进行中：升级到 Windows 11

硬件全部达标：UEFI + GPT、TPM 2.0 (Intel PTT)、Secure Boot 已启用、i5-12600KF、24 GB。

- 镜像：`Windows11_Client_x64_zh-cn_26300_9457.iso`，9,112,440,832 字节
- 下载中：`staging/download-iso.ps1`（16 MB 分片、断点续传），落盘 `C:\Users\Administrator\Downloads\Win11_zh-CN_x64.iso`
- 直链缓存在 `staging/win11-link.txt`（24 小时过期，过期需重新解析）

## 下一步（按顺序）

1. 确认 ISO 完整：9,112,440,832 字节，卷标 `*_X64FRE_ZH-CN_DV9`，`sources\install.wim` 可读
2. 运行 `staging/upgrade-win11.ps1 -Iso <iso>`（就地升级，保留文件和应用）
3. 重启完成后运行 `staging/wsl-bootstrap.ps1`（Store → MSI → `wsl --import` 三级回落）
4. 在 Ubuntu 里运行 `staging/ubuntu-setup.sh`
5. 汇报三条命令输出 + `free -h` / `nproc` / `df -h /`

## 环境注意事项

- **所有命令必须以 `danger-full-access` 执行**：DSH 沙箱层会让 `pwsh` 以 `0xC0000142`（DLL 初始化失败）立即退出。这是本机特有问题，不是命令写错。
- Windows PowerShell 5.1 按 ANSI 读取 `.ps1`，**脚本中不要写非 ASCII 字符**，否则语法报错；需要中文时存为带 BOM 的 UTF-8。
- 执行策略为 `Restricted`，运行脚本前需 `Set-ExecutionPolicy -Scope Process Bypass -Force`。
- `.wslconfig` 里 `memory=20GB` 与宿主 24 GB 的关系：`free -h` 应看到约 19–20 GB 总量、`nproc` 为 8、`df -h /` 为 ext4 的虚拟盘。

## 约束（不得违反）

- 不下载或从第三方获取 Sony 固件；`BODYDATA.DAT` 由用户提供
- 不换 QEMU 版本（补丁只对 11.1.2）
- 不改型号校验去支持其它相机
- 不关闭脚本里的 SHA256 校验
