# 08：深度精简、OTA 限制与 Google 服务

## 1. 执行原则

在确认 BL 已解锁、Magisk root 可用、完整官方 ROM 已保留后，按用户选择执行“深度清理”。

本次没有删除 `/system`、`/product` 或 `/cust` 中的 APK，也没有修改分区。使用的是：

```text
pm uninstall --user 0 <package>
```

这只移除当前用户 0 的安装和应用数据。系统包仍保留在只读分区，可通过 `cmd package install-existing --user 0 <package>` 恢复。

原始包清单、禁用状态和执行结果保存在本机 `E:\houji-debloat`，其中可能含账号信息，未提交公开仓库。仓库只保留不含账号的包名清单：

[config/houji-deep-debloat-packages.txt](../config/houji-deep-debloat-packages.txt)

## 2. 参考资料与本机核查

参考帖：

<https://www.52pojie.cn/thread-2137275-1-1.html>

帖子分析的是 `com.mobiletools.systemhelper`：联通设备管理组件可能采集双卡、基站、位置和应用使用信息，并与 `dm.wo.com.cn` 通信。

本机确实存在：

```text
package:/system/priv-app/SystemHelper/SystemHelper.apk=com.mobiletools.systemhelper
versionName=3.0.1-20250311
```

因此将其列入卸载清单。帖子中的具体域名、证书和反编译结论属于该样本分析，不能据此推断所有 Xiaomi 组件或所有 ROM 都有相同行为。

## 3. 实际清理范围

清单共 54 项，其中 `com.android.updater` 本来就不在当前用户安装列表；其余 53 项均返回 `Success`。

### 遥测、广告、诊断和推荐

包括但不限于：

```text
com.mobiletools.systemhelper
com.miui.analytics
com.miui.systemAdSolution
com.miui.contentcatcher
com.miui.uireporter
com.miui.bugreport
com.miui.misightservice
com.xiaomi.joyose
com.qualcomm.qti.devicestatisticsservice
com.xiaomi.registration
com.xiaomi.simactivate.service
com.xiaomi.security.onetrack
com.xiaomi.ab
com.xiaomi.ugd
com.xiaomi.aireco
com.miui.personalassistant
com.miui.hybrid
com.miui.cleanmaster
com.miui.huanji
com.miui.miservice
```

### 推广、视频、游戏、商城、主题和浏览器

```text
com.miui.video
com.miui.player
com.xiaomi.gamecenter
com.xiaomi.gamecenter.sdk.service
com.xiaomi.tinygame
com.xiaomi.shop
com.xiaomi.youpin
com.xiaomi.vipaccount
com.xiaomi.market
com.miui.themestore
com.android.browser
```

移除小米浏览器前，设备已有夸克等第三方浏览器及其账号数据；没有移除用户自行安装的应用。

### 小爱和语音助手

```text
com.miui.voiceassist
com.miui.voiceassistProxy
com.miui.voicetrigger
com.xiaomi.xaee
com.xiaomi.mibrain.speech
com.xiaomi.aiasst.service
com.xiaomi.aiasst.vision
```

### 小米账号、云服务和查找设备

```text
com.xiaomi.account
com.xiaomi.xmsf
com.xiaomi.xmsfkeeper
com.miui.cloudservice
com.miui.cloudbackup
com.miui.micloudsync
com.miui.newmidrive
com.xiaomi.micloud.sdk
com.xiaomi.finddevice
com.miui.findmy
```

移除后，小米账号登录、云同步、云备份、云盘和查找设备不可用。`com.miui.core`、设置、安全中心和电源管理等基础依赖仍保留。

### 米联、投屏和跨设备互联

```text
com.miui.mishare.connectivity
com.xiaomi.mi_connect_service
com.xiaomi.continuity.sdkapp
com.xiaomi.mirror
com.miui.carlink
```

这会影响小米互传、跨设备连接、投屏和 CarWith，但不影响 USB、Wi-Fi、蓝牙的基础通信。

## 4. 明确保留的关键组件

验证时以下包仍存在：

```text
com.android.systemui
com.android.settings
com.android.phone
com.xiaomi.phone
com.miui.home
com.miui.core
com.miui.securitycenter
com.miui.powerkeeper
com.miui.securitycore
com.android.providers.settings
com.android.providers.telephony
com.android.providers.contacts
com.xiaomi.location.fused
```

同时保留指纹、NFC、支付/钱包、相册、输入法和基础定位相关组件，避免影响解锁后的日常使用。

## 5. OTA 与自动更新

`com.android.updater` 已不在当前用户安装列表，因此卸载步骤返回 `SKIP_ABSENT`。仍写入：

```text
global ota_disable_automatic_update=1
secure miui_updates_auto_download=0
global miui_updates_auto_download=0
system update_auto_download=0
```

复查结果依次为 `1、0、0、0`，当前用户也没有 `com.android.updater`。

注意：

- 这不会修改 OTA 分区或阻止通过 Fastboot 手动刷机；
- 以后手动系统升级前，应先恢复完整官方包和匹配的 `init_boot`，并重新评估 Magisk；
- 不要在新版本上直接复用本次 Magisk 修补镜像。

## 6. Google 三件套

国行系统已预置：

| 包名 | 角色 | 版本 | 初始状态 |
|---|---|---|---|
| `com.google.android.gms` | Play services | `25.38.30 (260400-807569344)` | disabled |
| `com.google.android.gsf` | Google Services Framework | `16-13928101` | disabled |
| `com.android.vending` | Play 商店包 | `22.7.54-23` | disabled |

普通 shell 执行 `pm enable` 被拒绝：

```text
SecurityException: Shell cannot change component state for null to 1
```

改用 Magisk root 后成功：

```sh
su -c 'pm enable com.google.android.gms'
su -c 'pm enable com.google.android.gsf'
su -c 'pm enable com.android.vending'
```

三者随后均为 `ENABLED`，GMS 进程正常运行。

但当前预置的 `com.android.vending` 是没有 LAUNCHER Activity 的旧更新桩：

```text
cmd package resolve-activity --brief com.android.vending
No activity found
```

因此“包已启用”不等于“Play 商店界面已经可用”。完整商店 APK 的安装与验证见下一节。

## 7. 完整 Play 商店安装

旧 `vending` 更新桩没有商店界面，因此另外获取完整 APK。最终使用的下载页面：

<https://m.cr173.com/x/1578985>

安装信息：

```text
包名：com.android.vending
版本：54.9.11-34 [0] [PR] 1037598933
versionCode：85491140
文件大小：85,968,639 字节
MD5：4d65a5a02e2aa72d3eedcba42e71025a
SHA-256：eb44a7b457e3e4e92b643fd9520f75e43b63b16da1dfedc1c21038dec466f14d
```

下载后 MD5 与下载页面公布值一致，设备端 SHA-256 也与电脑端一致。执行：

```text
pm install -r /data/local/tmp/play-store.apk
Success
```

安装作为现有 `com.android.vending` 的更新成功，未绕过 Android 签名校验；这说明 APK 与系统预置包的签名兼容。安装后：

```text
cmd package resolve-activity --brief com.android.vending
com.android.vending/.AssetBrowserActivity
```

Play 商店进程正常启动，随后进入 GMS 的 Google 账号添加流程，界面显示“正在核对信息…”。没有出现 Play 商店崩溃。账号登录需要用户本人完成，仓库不保存账号或密码。

联系人、日历的 Google 同步适配器 `com.google.android.syncadapters.contacts` 和 `com.google.android.syncadapters.calendar` 本次未安装；GMS 已内置 Google 账号认证服务。

## 8. 第二轮桌面应用清理

在用户确认“小米附加工具、影音小说资讯、购物生活旅行、健康家居邮箱”四类后，又卸载了 35 个仍带桌面图标的应用。清单见：

[config/houji-second-cleanup-packages.txt](../config/houji-second-cleanup-packages.txt)

### 小米附加工具

```text
com.miui.notes
com.miui.weather2
com.miui.compass
com.miui.calculator
com.android.soundrecorder
com.miui.screenrecorder
com.xiaomi.scanner
com.duokan.phone.remotecontroller
com.miui.fm
com.miui.virtualsim
com.miui.mediaeditor
com.mfashiongallery.emag
```

### 影音、小说、资讯

```text
com.qiyi.video
com.hunantv.imgo.activity
com.smile.gifmaker
com.ss.android.ugc.aweme
tv.danmaku.bili
com.sina.weibo
com.ss.android.article.news
com.baidu.searchbox
com.UCMobile
com.dragon.read
com.phoenix.read
com.xs.fm
com.duokan.reader
```

### 购物、生活、旅行

```text
com.taobao.taobao
com.taobao.idlefish
com.xunmeng.pinduoduo
com.xingin.xhs
com.dianping.v1
com.tongcheng.android
com.alibaba.wireless
```

### 健康、家居、邮箱

```text
com.mi.health
com.xiaomi.smarthome
com.android.email
```

以上 35 项均返回 `Success`。清理前后包数量为 `375 → 340`，恰好减少 35 个，没有新增包。

保留的桌面入口包括：电话/联系人、短信、相机、小米相册、文件管理、设置、日历、时钟、下载、地图、支付宝、钱包、夸克、Play 商店、手机管家，以及 Termux、Shizuku、Magisk 和 dsh_app。

`com.android.gallery3d` 不存在不代表相册异常；本机使用的是 `com.miui.gallery`，该包保留且桌面入口正常。

## 9. 验证结果

包集合前后对比：`427 → 374`，恰好减少 53 个目标包，没有新增包，也没有目标包仍留在当前用户列表。

清理后：

```text
sys.boot_completed=1
ro.build.version.incremental=OS3.0.6.0.WNCCNXM
ro.boot.flash.locked=0
ro.boot.verifiedbootstate=orange
getenforce=Enforcing
su -c id -> uid=0(root) context=u:r:magisk:s0
```

网络测试：

```text
2 packets transmitted, 2 received, 0% packet loss
```

崩溃缓冲区曾出现一次：

```text
Process: com.miui.cloudservice
Unable to get package info for com.miui.cloudservice; is package not installed?
```

发生在云服务卸载过程中，是残留进程尝试初始化已移除包；之后该进程不存在，SystemUI、电话和桌面进程正常，没有发现持续崩溃。

## 10. 恢复被移除的包

将仓库中的包清单和恢复脚本推送到手机：

```powershell
adb push config\houji-deep-debloat-packages.txt /data/local/tmp/packages-round1.txt
adb push config\houji-second-cleanup-packages.txt /data/local/tmp/packages-round2.txt
adb push scripts\restore-packages.sh /data/local/tmp/restore-packages.sh
adb shell chmod 755 /data/local/tmp/restore-packages.sh
adb shell su -c 'sh /data/local/tmp/restore-packages.sh /data/local/tmp/packages-round1.txt'
adb shell su -c 'sh /data/local/tmp/restore-packages.sh /data/local/tmp/packages-round2.txt'
```

脚本逐项执行：

```text
cmd package install-existing --user 0 <package>
```

并删除本次写入的 OTA 限制设置。恢复应用不会自动恢复已清除的应用数据，也不等于重新登录小米账号或恢复云同步内容。
