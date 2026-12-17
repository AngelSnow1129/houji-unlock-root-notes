# 07：证据摘录

以下内容保留关键命令输出，设备序列号、无线网络地址和账号信息已省略。完整原始日志未纳入仓库。

## 初始设备

```text
ro.product.device=houji
ro.product.model=23127PN0CC
ro.build.version.release=16
ro.build.version.sdk=36
ro.build.version.security_patch=2026-01-01
ro.build.version.incremental=OS3.0.6.0.WNCCNXM
ro.boot.verifiedbootstate=green
ro.boot.flash.locked=1
ro.boot.veritymode=enforcing
ro.boot.slot_suffix=_b
```

## GPU exploit 失败

```text
Using phyaddr: 0x96a7d0000
found it: virt addr = ..., phyaddr = 0x96a7d0000
read output: fffbf3ec
kernel entry = b7efcfb4
CP_MEMCPY read for swapper_pg_dir successful.
second read sentinel: 45454545
Fail
can't get GPU r/w
```

第二次受控尝试：

```text
Using phyaddr: 0x9e3fbe000
read output: 45454545
second read sentinel: 45454545
Fail
can't get GPU r/w
```

## MQSAS 临时 root

```text
uid=0(root) gid=1000(system) groups=1000(system),0(root),1007(log),...
context=u:r:hypsys_ssi_default:s0
```

## ABL 写入回读

```text
abl_a 7db39d992aa9fb29578ced1b01784ac0217e912271fa203caf033718eaaf9f87
abl_b 3a7aed4a2bb07df0b6c9e499d4eaf3d91a4e802e239f2965037573a6e7f7228f
```

## GPT 恢复后的 BL 状态

```text
(bootloader) Verity mode: true
(bootloader) Device unlocked: true
(bootloader) Device critical unlocked: true
unlocked: yes
```

FRP：

```text
Erasing 'frp' OKAY
Finished. Total time: 0.014s
```

## 官方 ROM 信息

```text
Content-Length: 9615098608
MD5: 7b3a6eadf2eb12f196607f07a5a9ec61
SHA-256: 8280af016e80df30353a02b45dcc006e0f6e90a27271aad4af641f77871f6fa9
anti: 1
anti_version.txt: 1
```

线刷结果：

```text
Sending sparse 'super' 11/11 ... OKAY
Writing 'super' OKAY
Finished. Total time: 206.502s

flash boot_ab ... OKAY
Setting current slot to 'a' OKAY
Rebooting OKAY
FLASH_ALL_EXIT=0
```

## 官方系统恢复后

```text
houji
23127PN0CC
OS3.0.6.0.WNCCNXM
16
36
2026-01-01
2026-01-01
0
orange
enforcing
_a
1
Enforcing
```

## Magisk 镜像结构

```text
boot.img:
  HEADER_VER=4
  KERNEL_SZ=35363328
  RAMDISK_SZ=0

init_boot.img:
  HEADER_VER=4
  KERNEL_SZ=0
  RAMDISK_SZ=2308983
  RAMDISK_FMT=lz4_legacy
```

## Magisk 最终验证

```text
ROOT_ID:
uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0

MAGISK_VERSION:
31.1:MAGISK:R
31100

STATE:
1
OS3.0.6.0.WNCCNXM
_a
0
orange
Enforcing

APP:
versionCode=31100
versionName=31.1
```
