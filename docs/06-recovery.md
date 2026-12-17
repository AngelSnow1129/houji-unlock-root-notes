# 06：卸载 Root、救砖与重新上锁边界

## 1. 当前可用于恢复的资源

- 当前系统完整官方包：`OS3.0.6.0.WNCCNXM`；
- 官方原版 `init_boot.img`；
- Magisk 修补后的 `init_boot_a.img`；
- 完整 `boot.img`、`super.img` 和线刷脚本；
- 解锁前 A/B ABL 整分区备份；
- 原版与解锁 GPT；
- A/B 两个槽位，当前活动槽为 A。

具体路径和哈希见 `artifacts/artifact-manifest.json`。

## 2. 只卸载 Magisk，保留现有数据

优先考虑在 Magisk App 内使用恢复/卸载功能，并按 App 提示操作。

如果明确只移除 A 槽的 Magisk patch，可在 Fastboot 刷入同版本官方 `init_boot`：

```powershell
fastboot getvar current-slot
fastboot flash init_boot_a .\init_boot.img
fastboot reboot
```

该操作只恢复 A 槽 init_boot，不应同时刷入旧 `boot.img`、vbmeta 或 GPT。`/data/adb` 中的模块和策略数据可能仍保留，但没有 Magisk init 后不会随系统加载。

如果当前槽位不是 A，必须把命令中的 `_a` 改成实际槽位，不能照抄。

## 3. 系统无法正常启动

按顺序处理：

1. 长按电源键强制重启；
2. 进入 Fastboot，确认 `product: houji`、当前槽位和 `unlocked: yes`；
3. 若问题发生在 Magisk 后，优先恢复当前槽位的官方 `init_boot`；
4. 若仍无法启动，使用完整官方 `flash_all.bat` 恢复；
5. 若 Fastboot 也无法连接，再检查 USB 驱动、线缆、充电和 9008 设备状态，不要继续盲目刷 GPT。

完整线刷会清除数据，并把启动链恢复到 `OS3.0.6.0.WNCCNXM`。不要运行 `flash_all_lock.bat`，除非确实理解重新上锁条件并准备再次清空数据。

## 4. ABL 备份的限制

`abl_a_orig.img` 和 `abl_b_orig.img` 是解锁前从本机读取的完整 8 MiB 分区镜像，不是通用 ABL 文件。

它们只适用于：

- 同一台设备；
- 确实需要回到当时 ABL 内容的恢复场景；
- 清楚整分区写入会覆盖备份之后的所有 ABL 分区变化。

在已经刷入官方新版 ABL、完成系统升级或防回滚版本变化后，不应随意把旧备份整分区写回。常规系统恢复优先使用匹配的官方线刷包。

## 5. GPT 的限制

- `gpt_both4.bin` 是原版 GPT；
- `unlockgpt_both4.bin` / `blgpt_both4.bin` 是解锁流程使用的修改版；
- 两者都针对 LUN4，文件大小只有 45,056 字节；
- 不要刷到其他 LUN，也不要用于其他机型。

解锁完成后已恢复原版 GPT。正常使用和后续 Magisk 升级不需要再次刷修改版 GPT。

## 6. 关于重新上锁

不要在以下状态重新上锁：

- 使用工程 ABL；
- 使用修改版 GPT；
- 运行非官方或未通过完整 AVB 校验的启动镜像；
- 只恢复了部分分区；
- 无法确认当前系统是否能正常启动。

重新上锁会清除数据，并要求完整、匹配且可通过校验的官方固件。当前目标是保留解锁和 Magisk，因此没有执行任何上锁命令。
