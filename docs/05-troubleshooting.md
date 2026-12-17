# 05：故障处理与实际坑点

## 1. `can't find target` / `can't get GPU r/w`

含义：GPU/KGSL 读写原语或内核地址解析未成功。先保留完整输出，确认失败阶段，不要无限循环 `CHEESE_ATTEMPT`。

本次：

- 第一次地址 `0x96a7d0000` 曾找到目标，但页表第二次读取失败；
- 第二次地址 `0x9e3fbe000` 只读到失败标记；
- 两次均未执行到 setuid/SELinux 补丁。

处理边界：

- 不要混用 K80 与 Xiaomi14 的硬编码地址；
- 不要把 `su: setuid: Operation not permitted` 当成文件权限问题；
- 设备掉线或重启后先恢复连接，再决定是否进行下一次单次测试；
- 若没有匹配当前内核的偏移或 patchfinder，继续盲试的收益很低。

## 2. ADB 显示设备，但协议层为空

Windows 可能仍显示 `Android ADB Interface`，而 `adb devices` 没有设备。本次有效的恢复方式包括：

```powershell
adb kill-server
adb start-server
pnputil.exe /restart-device 'USB\VID_18D1&PID_4E11\<INSTANCE_ID>'
```

设备重新授权后再检查：

```powershell
adb devices -l
adb get-state
```

不要在 `offline`、`unauthorized` 或设备消失时运行刷写脚本。

## 3. 大文件 pull 卡住、`error: closed` 或反复掉线

本次 USB ADB 在以下操作后多次失联：

- 推送或拉取数 MB 文件；
- 连续执行小块 base64 读取；
- 频繁启动新的 adb 进程。

Fastboot 本身相对稳定，因此策略是：

1. Fastboot 刷写继续使用 USB；
2. ADB 文件传输和调试改用无线 ADB；
3. 传输后必须比较 SHA-256，不能只看文件大小。

## 4. 无线 ADB 配对

手机打开：

```text
开发者选项 → 无线调试 → 使用配对码配对设备
```

配对页面会显示 IP、配对端口和 6 位配对码：

```powershell
adb pair <PHONE_WIFI_IP>:<PAIR_PORT> <PAIR_CODE>
adb mdns services
adb connect <PHONE_WIFI_IP>:<CONNECT_PORT>
```

配对端口与无线调试主页面的连接端口不同。配对码是一次性敏感信息，不应写入仓库或日志。

无线端口可能在重连后变化。若旧地址失效，重新执行 `adb mdns services`，不要一直重复连接旧端口。

## 5. HyperOS 拒绝 `adb shell input tap`

报错：

```text
java.lang.SecurityException: Injecting input events requires ... INJECT_EVENTS permission
```

这不是 root 失效，也不能通过 `adb shell` 直接授予普通 shell 该权限。可在手机上手动操作，或在确认用途后开启开发者选项中的“USB 调试（安全设置）”。该选项通常要求 USB 连接和小米账号相关验证；本次最终由用户手动允许 Shell，没有依赖模拟点击。

## 6. 自动恢复任务长时间等待 Fastboot

自动脚本设置了设备序列号、`product`、`unlocked` 和脚本内容检查。两次都在刷写前因设备消失而超时：

```text
AUTOMATION_STOPPED：等待 Fastboot 设备超时，未执行刷写
```

判断是否已经开始刷写，不能只看任务失败，应检查：

- 是否生成 `flash_all-restore.log`；
- 日志中是否出现 `FLASH START` 和具体分区写入；
- 手机当前位于系统、Fastboot 还是其他模式。

没有线刷日志时，可认定未执行 `flash_all.bat`。

## 7. Ennea 启动后 USB 消失

`fastboot boot 8650-Ennea.img` 返回 OKAY 后设备可能重新枚举或黑屏。不要反复发送 GPT 写入命令。

本次处理：长按电源约 10 秒，再按住音量下 + 电源键进入 Fastboot。重新连接后先读取 `unlocked`，再恢复原版 GPT。

## 8. 干净线刷后没有 ADB

`flash_all.bat` 清除数据后，开发者选项和 USB 调试默认关闭。Windows 只显示 MTP 是正常现象。重新开启 USB 调试并允许电脑授权即可，不需要再次解锁。

## 9. `orange` 是不是异常

不是。`ro.boot.verifiedbootstate=orange` 表示引导链处于解锁状态。只有同时出现 `flash.locked=1`、Fastboot `unlocked: no` 等证据时，才说明 BL 可能重新上锁。

## 10. 如何避免再次发生

- 解锁前先下载完整官方 Fastboot 包；
- 不在设备掉线时无限回车重试；
- 刷 GPT、ABL、init_boot 前核对槽位和文件哈希；
- 所有脚本都应在真正写入前检查 `product` 与 `unlocked`；
- 保留当前可启动槽位和完整官方包；
- 不把设备序列号、配对码、账号信息或访问令牌提交到仓库。
