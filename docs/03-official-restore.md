# 03：官方完整系统恢复

## 1. 为什么必须刷完整包

解锁阶段使用的旧版 `flash_all.bat` 擦除了 `boot_ab`，却没有刷入 `boot.img`；同时 `vendor_boot`、`init_boot`、`dtbo` 等被降级到旧版。仅补一个旧 `boot.img` 不能保证与当前系统的 `super`、vendor 和内核匹配。

因此选择与原系统完全相同的官方 Fastboot 包，而不是使用 MIROOT 中的旧 boot 救急。

## 2. 精确匹配的 ROM

```text
版本：OS3.0.6.0.WNCCNXM
代号：houji
Android：16
区域：中国国行
文件名：
houji_images_OS3.0.6.0.WNCCNXM_20260113.0000.00_16.0_cn_7b3a6eadf2.tgz
```

官方 CDN：

<https://cdnorg.d.miui.com/OS3.0.6.0.WNCCNXM/houji_images_OS3.0.6.0.WNCCNXM_20260113.0000.00_16.0_cn_7b3a6eadf2.tgz>

校验值：

```text
大小：9,615,098,608 字节
MD5：7b3a6eadf2eb12f196607f07a5a9ec61
SHA-256：8280af016e80df30353a02b45dcc006e0f6e90a27271aad4af641f77871f6fa9
```

HTTP 头实测为 `200 OK`，支持 Range。下载时官方 CDN 单连接速度较慢，因此使用 16 个分段连接；分段文件支持断点续传，合并后重新计算 MD5，与发布值一致。

## 3. 解压与脚本检查

实际解压目录：

```text
E:\houji-fastboot-OS306\extracted\houji_images_OS3.0.6.0.WNCCNXM_16.0
```

关键文件：

```text
images\boot.img        100,663,296 字节
images\init_boot.img     8,388,608 字节
images\super.img     7,967,836,076 字节
images\abl.elf            307,000 字节
flash_all.bat               5,751 字节
```

刷写前检查：

- 脚本两次校验 `product: houji`；
- 设备防回滚版本 `anti: 1`，包内 `anti_version.txt` 也是 `1`，检查通过；
- 44 个生效镜像引用全部存在；
- 包含 `super`、`boot`、modem、modemfirmware 等完整分区；
- 未发现 `oem lock`、`flashing lock` 或其他重新上锁命令；
- 脚本最后执行 `set_active a` 和 `reboot`。

可以使用仓库脚本重复检查：

```powershell
.\scripts\validate-fastboot-package.ps1 `
  -RomDir 'E:\houji-fastboot-OS306\extracted\houji_images_OS3.0.6.0.WNCCNXM_16.0'
```

## 4. 设备复核

开始前必须满足：

```text
product: houji
current-slot: a
unlocked: yes
Device unlocked: true
Device critical unlocked: true
```

如果 `unlocked` 不是 `yes`，不要继续使用修改版 GPT、工程 ABL 或非匹配镜像。

## 5. 执行恢复

将新版 platform-tools 所在目录放到 `PATH` 前面，进入 ROM 目录后运行：

```powershell
$env:Path = 'D:\download\MIROOT\adb;' + $env:Path
Set-Location 'E:\houji-fastboot-OS306\extracted\houji_images_OS3.0.6.0.WNCCNXM_16.0'
.\flash_all.bat
```

实际结果：

- `super` 分为 11 个 sparse 分片，全部发送和写入成功，耗时约 206 秒；
- `userdata` 分为 4 个分片，写入成功；
- modem、modemfirmware、boot、vendor_boot、recovery 等均成功；
- `set_active a` 成功；
- `flash_all.bat` 退出码为 `0`；
- 手机自动重启。

完整日志：

```text
E:\houji-fastboot-OS306\flash_all-restore.log
```

## 6. 开机与系统验证

干净线刷后 USB 调试默认关闭，手机先被 Windows 识别为 MTP。重新开启 USB 调试并授权后读取：

```text
ro.product.device=houji
ro.product.model=23127PN0CC
ro.build.version.incremental=OS3.0.6.0.WNCCNXM
ro.build.version.release=16
ro.build.version.sdk=36
ro.build.version.security_patch=2026-01-01
ro.boot.flash.locked=0
ro.boot.verifiedbootstate=orange
ro.boot.veritymode=enforcing
ro.boot.slot_suffix=_a
sys.boot_completed=1
getenforce=Enforcing
```

`orange` 是解锁后的正常警告状态；`veritymode=enforcing` 和 SELinux Enforcing 与 BL 解锁并不矛盾。

至此，系统恢复完成，BL 仍保持解锁。
