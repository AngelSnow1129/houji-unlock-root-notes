# Xiaomi 14（houji）BL 解锁、官方恢复与 Magisk Root 记录

本仓库记录 2026-12-17 在一台 Xiaomi 14 国行 `23127PN0CC` 上实际完成的操作，包括失败的 GPU exploit、替代提权链路、工程 ABL 与 GPT 解锁、官方完整线刷恢复，以及 Magisk v31.1 Root。

仅用于本人设备维护、授权测试和技术研究。解锁与刷机会清除数据，错误刷写引导链或 GPT 可能导致设备无法启动。不要在未确认机型、版本和回滚路径时照搬命令。

## 当前最终状态

| 项目 | 状态 |
|---|---|
| 设备 | Xiaomi 14，`houji`，`23127PN0CC`，SM8650 |
| 系统 | `OS3.0.6.0.WNCCNXM`，Android 16，SDK 36 |
| 安全补丁 | 2026-01-01 |
| 槽位 | A 槽，`_a` |
| BL | 已解锁，`ro.boot.flash.locked=0`，`unlocked: yes` |
| 启动校验 | `orange`，属于 BL 解锁后的正常状态 |
| AVB / SELinux | `veritymode=enforcing`，SELinux `Enforcing` |
| Root | Magisk `31.1:MAGISK:R`，版本代码 `31100` |
| Root 验证 | `su -c id` 返回 `uid=0(root)`，上下文 `u:r:magisk:s0` |
| 深度精简 | 两轮共执行 88 个当前用户包卸载，可用 `install-existing` 恢复 |
| OTA | `com.android.updater` 已不在当前用户，自动更新设置已限制 |
| Google 服务 | GMS、GSF 已启用；Play 商店更新至 `54.9.11-34`，可启动并进入账号登录流程 |
| 数据 | 已在解锁和官方线刷过程中清除 |

## 关键结论

1. 原解锁包的 GPU exploit 没有完成提权，失败点是 KGSL 物理读写或内核页表解析，不是缺少 `abl.elf`。
2. 原 RAR 与解压目录都缺少 `abl.elf`；`D:\download\MIROOT\8g3-unlock\Xiaobao\Xiaomi14\images` 中的 ABL 与该脚本属于同一套旧固件，可补齐资源，但不能解决 exploit 兼容性问题。
3. 实际成功的替代链路是：Fastboot 临时设置 Permissive，再通过 `miui.mqsas.IMQSNative` 获得 `uid=0`，备份并写入工程 ABL。
4. 解锁流程会擦除 `boot_ab`。在没有完整官方 ROM 的情况下继续操作，会导致只能停留在 Fastboot，不能正常启动系统。以后应先下载并校验完整线刷包，再开始解锁。
5. 官方 `OS3.0.6.0.WNCCNXM` 完整包恢复成功，`super.img`、`boot.img`、modem 等均正常写入，`flash_all.bat` 没有重新上锁命令。
6. 本机 `boot.img` 没有 ramdisk，`init_boot.img` 包含 ramdisk，因此 Magisk 应修补并刷入 **`init_boot_a`**，不是 `boot_a`，也不是 `recovery`。
7. Magisk v31.1 取消传统交互式 root 请求弹窗，需要在 App 的“超级用户”页预先允许 Shell。授权后 `su` 正常工作。

## 文档导航

- [01：初始失败与资源核对](docs/01-initial-failure.md)
- [02：临时提权与 BL 解锁](docs/02-unlock.md)
- [03：官方完整系统恢复](docs/03-official-restore.md)
- [04：Magisk v31.1 Root](docs/04-magisk.md)
- [05：故障处理与实际坑点](docs/05-troubleshooting.md)
- [06：卸载 Root、救砖与重新上锁边界](docs/06-recovery.md)
- [07：证据摘录](docs/07-evidence.md)
- [08：深度精简、OTA 限制与 Google 服务](docs/08-debloat-google.md)
- [制品清单与哈希](artifacts/artifact-manifest.json)
- [第一轮深度精简包清单](config/houji-deep-debloat-packages.txt)
- [第二轮桌面应用清理清单](config/houji-second-cleanup-packages.txt)

## 快速验证

在已安装 ADB 的电脑上执行：

```powershell
.\scripts\verify-state.ps1 -Adb 'D:\download\MIROOT\adb\adb.exe' -CheckRoot
```

只检查系统和 BL 状态，不调用 `su`：

```powershell
.\scripts\verify-state.ps1 -Adb 'adb'
```

刷写前检查解压后的官方 ROM 目录：

```powershell
.\scripts\validate-fastboot-package.ps1 -RomDir 'E:\houji-fastboot-OS306\extracted\houji_images_OS3.0.6.0.WNCCNXM_16.0'
```

## 仓库边界

仓库只保存文本、脚本和哈希，不包含以下大文件：

- 约 9.6 GB 的官方 ROM 归档及解压后的 `super.img`；
- Magisk APK；
- 原版或修补后的 `init_boot.img`；
- 8 MiB 的 ABL 整分区备份；
- 包含设备序列号、无线配对码或账号信息的原始日志。

这些文件的实际位置、大小和 SHA-256 记录在制品清单中。清单中的路径是本次操作机器上的路径，换电脑后需要按实际位置调整。

## 参考来源

- [Magisk 官方安装说明](https://topjohnwu.github.io/Magisk/install.html)
- [Magisk v31.1 发布页](https://github.com/topjohnwu/Magisk/releases/tag/v31.1)
- [OS3.0.6.0.WNCCNXM Fastboot 包信息](https://mifirm.net/download/20428)
- [Mi8G3-Unlocker 项目](https://github.com/Linuxoid-cn/Mi8G3-Unlocker)
- [MIROOT：MQSAS 与 8G3 流程参考](https://github.com/lichen780/MIROOT)
