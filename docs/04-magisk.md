# 04：Magisk v31.1 Root

## 1. 选择修补分区

从刚下载的同版本官方包读取 Android boot image header：

```text
boot.img
  HEADER_VER=4
  KERNEL_SZ=35363328
  RAMDISK_SZ=0

init_boot.img
  HEADER_VER=4
  KERNEL_SZ=0
  RAMDISK_SZ=2308983
  RAMDISK_FMT=lz4_legacy
```

因此 ramdisk 位于 `init_boot`，应修补并刷入：

```text
init_boot_a
```

不需要修补 `boot.img`，也不需要刷 `recovery`。当前是 A/B 设备，只操作当前 A 槽，保留 B 槽作为额外恢复空间。

## 2. Magisk APK

使用当时的官方最新稳定版 v31.1：

```text
文件名：Magisk-v31.1.apk
大小：10,679,283 字节
SHA-256：89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7
```

GitHub 发布页的摘要与下载后计算结果一致。安装：

```powershell
adb install -r Magisk-v31.1.apk
```

将同版本官方 `init_boot.img` 推送到手机。官方文档要求在目标手机上完成修补，不要直接使用别人分享的修补镜像。

## 3. 实际修补方式

常规方式是在 Magisk App 中选择：

```text
安装 → 修补固件 / 镜像 → 从存储选择 → init_boot.img
```

本次为保留可审计的命令记录，使用 APK 内自带的官方修补脚本和原生二进制，在手机端执行同一套流程。

从 APK 提取：

```text
assets/boot_patch.sh
assets/util_functions.sh
lib/arm64-v8a/libmagiskboot.so   → magiskboot
lib/arm64-v8a/libmagisk.so       → magisk
lib/arm64-v8a/libmagiskinit.so   → magiskinit
lib/arm64-v8a/libinit-ld.so      → init-ld
```

准备目录：

```text
/data/local/tmp/magisk-patch-v311
```

把上述文件和官方 `init_boot.img` 放入同一目录，全部赋予可执行权限。检测 preinit：

```text
./magisk --preinit-device
metadata
```

执行修补：

```sh
cd /data/local/tmp/magisk-patch-v311
BOOTMODE=true \
PREINITDEVICE=metadata \
KEEPVERITY=true \
KEEPFORCEENCRYPT=true \
PATCHVBMETAFLAG=false \
RECOVERYMODE=false \
sh ./boot_patch.sh init_boot.img
```

关键结果：

```text
Stock boot image detected
Patching ramdisk
Pre-init storage partition: metadata
Repacking boot image
Repack to boot image: [new-boot.img]
patch_exit=0
```

输出：

```text
new-boot.img：8,388,608 字节
SHA-256：62e2ed7a019ed218bcb6c07be68e379b1925331cde2b698c33d3badfb0394dde
```

`KEEPVERITY=true`、`KEEPFORCEENCRYPT=true`，没有关闭 dm-verity，也没有修改 vbmeta。

## 4. 回传与刷写

由于 USB ADB 大文件传输反复掉线，最终通过无线 ADB 拉取：

```powershell
adb connect <PHONE_WIFI_IP>:<ADB_PORT>
adb pull /sdcard/Download/magisk_patched_v311.img `
  E:\houji-root-magisk\magisk_patched_v31.1_init_boot_a.img
```

电脑端再次校验大小和 SHA-256，与手机端完全一致。

重启到 Fastboot 并确认：

```text
product: houji
current-slot: a
unlocked: yes
```

只刷 A 槽：

```text
fastboot flash init_boot_a magisk_patched_v31.1_init_boot_a.img
```

返回：

```text
Sending 'init_boot_a' OKAY
Writing 'init_boot_a' OKAY
```

重启后系统正常完成开机，没有卡 Logo。

## 5. v31.1 的 Shell 授权变化

启动后可以看到：

```text
magiskd  root
com.topjohnwu.magisk:root:0  root
/debug_ramdisk/su -> ./magisk
/product/bin/su -> ./magisk
```

但普通 ADB shell 最初执行：

```text
su -c id
Permission denied
```

这不是修补失败。Magisk v31.1 的发布说明明确取消传统交互式 root 请求弹窗，改为预先在“超级用户”页授权。

在手机上打开：

```text
Magisk → 超级用户 → Shell / SharedUID / com.android.shell → 允许
```

授权后最终验证：

```text
$ su -c id
uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0

$ su -c "magisk -v"
31.1:MAGISK:R

$ su -c "magisk -V"
31100
```

同时：

```text
sys.boot_completed=1
ro.boot.slot_suffix=_a
ro.boot.flash.locked=0
ro.boot.verifiedbootstate=orange
getenforce=Enforcing
```

## 6. 后续升级原则

- 每次系统升级后，必须取得**对应新版本**的 `init_boot.img` 重新修补。
- 不要复用本次镜像到其他版本，即使版本号只相差一个小版本。
- 不要使用 MIROOT 中旧内核 `6.1.25` 的 boot 替代当前镜像。
- 不要在未确认槽位时执行 `fastboot flash init_boot`；推荐显式使用 `init_boot_a` 或 `init_boot_b`。
- 不需要为了 Magisk 额外执行 `fastboot flash vbmeta --disable-verity --disable-verification`。
