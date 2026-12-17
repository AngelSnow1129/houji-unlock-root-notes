# 01：初始失败与资源核对

## 1. 初始环境

时间：2026-12-17 00:46 左右。

| 项目 | 初始值 |
|---|---|
| 设备 | Xiaomi 14 / `houji` / `23127PN0CC` |
| 系统 | `OS3.0.6.0.WNCCNXM` |
| Android | 16 / SDK 36 |
| 安全补丁 | 2026-01-01，vendor 补丁相同 |
| 内核 | `6.1.118-android14-11-gca0ef6d17716-ab13624819` |
| SoC | SM8650 / pineapple |
| 槽位 | `_b` |
| 校验状态 | `green`、`flash.locked=1`、`veritymode=enforcing` |
| ADB 身份 | `uid=2000(shell)`，SELinux `Enforcing` |

运行的脚本是原解锁包中的 `toUnlock.bat` → `8g3-unlock.bat`，机型选择 3（Xiaomi 14）。

## 2. 首次失败现场

控制台关键输出：

```text
Current process PID: 15824
Using phyaddr: 0x96a7d0000
can't find target
can't get GPU r/w
Current process PID: 15824
Using phyaddr: 0x9e3fbe000
验证输出: adb.exe: no devices/emulators found
Root权限获取失败，请保持通信稳定回车重新尝试获取
```

已推送的 `/data/local/tmp/su` 执行结果：

```text
setuid: Operation not permitted
```

判断：exploit 没有完成内核补丁，`su` 的 `setuid(0)` 自然失败。此时反复回车只会重复物理地址尝试和 ADB 重连，不能修复兼容性。

## 3. 后续两次受控尝试

设备恢复连接后，设置 `CHEESE_NO_RETRY=1`，每次只运行一个映射地址：

```powershell
adb shell 'CHEESE_NO_RETRY=1 CHEESE_ATTEMPT=0 /data/local/tmp/exploit'
adb shell 'CHEESE_NO_RETRY=1 CHEESE_ATTEMPT=1 /data/local/tmp/exploit'
```

结果：

- `ATTEMPT=0`：找到目标并读到内核入口，但第二次页表读取的哨兵为 `45454545`，随后 `Fail`。
- `ATTEMPT=1`：首次读取即为 `45454545`，第二次读取仍为失败标记。
- 两次之后设备均未重启，`boot_id` 和 uptime 连续，`su` 仍不能提权。

对应源码中的失败位置是在 `swapper_pg_dir` / 页表解析阶段，尚未执行后面的 `__sys_setuid` 和 SELinux 补丁。因此不能把失败归因于 `su` 文件权限。

## 4. 两套 exploit 的实际差异

Xiaomi14 与 Redmik80 的 `exploit` 都是 33,880 字节，仅有少量指令和常量不同。反汇编出的两个物理地址常量为：

| 版本 | `selinux_state` 候选地址 | `__sys_setuid` 候选地址 |
|---|---:|---:|
| Xiaomi14 | `0xAA2293D0` | `0xA80CD724` |
| Redmik80 | `0xAA3290B0` | `0xA80DBCFC` |

不能因为 SoC 相同就混用 K80 版本。即使地址接近，不同内核构建的页表布局、符号和补丁位置也可能不同。

## 5. ABL 缺失核查

当前包所有机型的 `images\abl.elf` 都不存在；原始 `Mi8g3-unlock-highversion-windows-auto-release.rar` 内也没有该文件，因此不是解压软件或杀毒软件单独删除。

`D:\download\MIROOT\8g3-unlock\Xiaobao\Xiaomi14\images` 中有：

```text
abl.elf   241464 bytes
SHA-256 d1eae17386be957cac95af3fd22b30c1e5dce8948ddfb33459bd80d967d9cbe8
CRC32   e59661a1（与 crclist.txt 一致）
```

与原包 Xiaomi14 目录比较：

- 57 个共有文件逐字节相同；
- Xiaobao 额外包含 `abl.elf` 和 `boot.img`；
- 原包额外包含 `gpt_both4.bin`；
- 原包 `flash_all.bat` 注释掉了 `boot.img` 刷写，Xiaobao 版本会刷入 `boot.img`。

因此只复制 `abl.elf`，保留原脚本，不整体覆盖目录。复制后校验 SHA-256 一致，`flash_all.bat` 的 33 个生效镜像引用全部存在。

这次补全只解决后续 ABL 资源缺失，不解决 GPU exploit 失败。
