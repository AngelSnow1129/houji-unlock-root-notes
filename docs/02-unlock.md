# 02：临时提权与 BL 解锁

## 1. 推荐的事前顺序

实际操作中，完整官方 ROM 是解锁后才下载的，导致中间有一段时间无法启动系统。更稳妥的顺序应为：

1. 确认机型、当前系统版本、槽位和电量；
2. 下载与当前版本完全匹配的官方 Fastboot 包，校验 MD5；
3. 解压并确认 `boot.img`、`init_boot.img`、`super.img` 和刷写脚本齐全；
4. 准备稳定的数据线、USB 接口和无线 ADB；
5. 再进行临时提权、ABL 备份和解锁；
6. 解锁结束后立即恢复完整官方系统，不要长期停留在旧固件和工程 ABL 状态。

以下记录实际成功路径。

## 2. Fastboot 临时 Permissive

重启到 Fastboot：

```powershell
adb reboot bootloader
fastboot devices
fastboot getvar product
fastboot getvar unlocked
```

本机返回 `product: houji`、`unlocked: no`。执行：

```text
fastboot oem set-gpu-preemption 0 androidboot.selinux=permissive
```

设备返回 `OKAY`。继续启动：

```text
fastboot continue
```

回系统后验证：

```text
getenforce
Permissive
```

该步骤只改变本次启动的 SELinux 模式，没有写入 `abl`、`boot` 或 `vbmeta`。重启后会恢复 Enforcing，除非再次注入。

## 3. MQSAS 高权限命令验证

设备存在服务：

```text
Service miui.mqsas.IMQSNative: found
```

先执行无修改的 `id`：

```powershell
adb shell 'rm -f /sdcard/mqsas-id.txt; service call miui.mqsas.IMQSNative 21 i32 1 s16 "id" i32 1 s16 "" s16 "/sdcard/mqsas-id.txt" i32 30'
adb shell 'cat /sdcard/mqsas-id.txt'
```

关键输出：

```text
uid=0(root) gid=1000(system) groups=1000(system),0(root),...
context=u:r:hypsys_ssi_default:s0
```

这不是安装好的 Magisk，而是特定系统服务在 Permissive 环境下提供的一次性高权限命令执行能力。

## 4. 备份 A/B ABL

确认真实分区：

```powershell
adb shell 'service call miui.mqsas.IMQSNative 21 i32 1 s16 "ls" i32 1 s16 "-l /dev/block/by-name/abl_a /dev/block/by-name/abl_b" s16 "/sdcard/mqsas-abl-ls.txt" i32 30'
adb shell 'cat /sdcard/mqsas-abl-ls.txt'
```

本机链接为 `abl_a -> /dev/block/sde9`、`abl_b -> /dev/block/sde38`。

分别读取整个分区：

```text
dd if=/dev/block/by-name/abl_a of=/data/local/tmp/abl_a_orig.img bs=4096
dd if=/dev/block/by-name/abl_b of=/data/local/tmp/abl_b_orig.img bs=4096
```

两份输出均为 `2048+0 records in`、`2048+0 records out`，即 8,388,608 字节。更改权限后通过 ADB 拉取到电脑。

哈希：

```text
abl_a_orig.img
862c7ba1572e78d7079822d351f4c2c412eaff9fb878df2600bb8b0790898e32

abl_b_orig.img
674c36cbe4deacbb5cbdf1cf10690599237ee31b0b4ebdbcaa5a6d412d8ef15e
```

## 5. 写入工程 ABL 并回读校验

推送：

```powershell
adb push abl.elf /data/local/tmp/abl_engineering.elf
adb shell sha256sum /data/local/tmp/abl_engineering.elf
```

写入两个槽位：

```text
dd if=/data/local/tmp/abl_engineering.elf of=/dev/block/by-name/abl_a bs=4096 conv=notrunc
dd if=/data/local/tmp/abl_engineering.elf of=/dev/block/by-name/abl_b bs=4096 conv=notrunc
```

每次写入 241,464 字节。`conv=notrunc` 很重要，避免把整个 8 MiB 块设备截断成镜像大小。

写入后对整个分区执行 `sha256sum`，与“原分区备份前缀替换为 ABL、其余字节保持不变”的预期值比较：

```text
abl_a 7db39d992aa9fb29578ced1b01784ac0217e912271fa203caf033718eaaf9f87
abl_b 3a7aed4a2bb07df0b6c9e499d4eaf3d91a4e802e239f2965037573a6e7f7228f
```

两者均完全匹配，证明写入正确且未改动分区其余部分。

## 6. 旧版线刷与 GPT

重启到 Fastboot 后，`unlocked` 仍为 `no`，但工程 ABL 已允许后续刷写。

运行原包中 Xiaomi14 的 `flash_all.bat`。所有生效分区均返回成功，包括 ABL、XBL、TZ、DSP、init_boot、vendor_boot、dtbo、metadata、userdata 和 recovery。脚本最后切换到 A 槽并重启 Fastboot。

注意：这份旧脚本执行了：

```text
fastboot erase boot_ab
```

但注释掉了 `fastboot flash boot_ab ...`，所以执行后设备没有可启动的 boot 镜像。

随后：

```powershell
fastboot flash partition:4 unlockgpt_both4.bin
fastboot boot 8650-Ennea.img
```

两条命令均返回 `OKAY`。Ennea 临时启动后 USB 断开，需要手动长按电源并进入 Fastboot。重新进入后，在恢复 GPT 前读取到：

```text
unlocked: yes
```

然后恢复原版 GPT：

```powershell
fastboot flash partition:4 gpt_both4.bin
```

恢复后验证：

```text
Device unlocked: true
Device critical unlocked: true
unlocked: yes
```

最后执行：

```text
fastboot erase frp
```

返回 `OKAY`。

## 7. 此阶段的设备状态

BL 已解锁、FRP 已擦除、原版 GPT 已恢复，但系统启动链不完整。此时不要把“解锁成功”误认为“手机已经可正常使用”，也不要直接重启后以为是系统故障；下一步必须刷入包含 `boot.img` 和 `super.img` 的完整官方 ROM。
