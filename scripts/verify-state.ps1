[CmdletBinding()]
param(
    [string]$Adb = 'adb',
    [string]$ExpectedVersion = 'OS3.0.6.0.WNCCNXM',
    [switch]$CheckRoot
)

$ErrorActionPreference = 'Stop'

function Get-DeviceSerial {
    $lines = & $Adb devices 2>&1
    $serials = @()
    foreach ($line in $lines) {
        if ($line -match '^(\S+)\s+device\s*$') {
            $serials += $Matches[1]
        }
    }
    if ($serials.Count -eq 0) {
        throw '没有已授权且处于 device 状态的 ADB 设备。'
    }
    if ($serials.Count -gt 1) {
        throw '检测到多台 ADB 设备，请只保留一台，或改用 -Adb 包装脚本指定设备。'
    }
    return $serials[0]
}

function Get-PhoneProperty {
    param([string]$Serial, [string]$Name)
    $value = & $Adb -s $Serial shell getprop $Name 2>$null
    return ($value | Out-String).Trim()
}

$serial = Get-DeviceSerial
Write-Output "ADB 设备已连接（序列号不显示）。"

$device = Get-PhoneProperty -Serial $serial -Name 'ro.product.device'
$version = Get-PhoneProperty -Serial $serial -Name 'ro.build.version.incremental'
$slot = Get-PhoneProperty -Serial $serial -Name 'ro.boot.slot_suffix'
$locked = Get-PhoneProperty -Serial $serial -Name 'ro.boot.flash.locked'
$state = Get-PhoneProperty -Serial $serial -Name 'ro.boot.verifiedbootstate'
$booted = Get-PhoneProperty -Serial $serial -Name 'sys.boot_completed'
$selinux = (& $Adb -s $serial shell getenforce 2>$null | Out-String).Trim()
$identity = (& $Adb -s $serial shell id 2>$null | Out-String).Trim()

[pscustomobject]@{
    Device = $device
    Version = $version
    Slot = $slot
    FlashLocked = $locked
    VerifiedBootState = $state
    BootCompleted = $booted
    SELinux = $selinux
    ShellIdentity = $identity
} | Format-List

if ($device -ne 'houji') { throw "设备代号不是 houji：$device" }
if ($version -ne $ExpectedVersion) { throw "系统版本与预期不符：$version / $ExpectedVersion" }
if ($booted -ne '1') { throw '系统尚未完成开机：sys.boot_completed != 1' }
if ($locked -ne '0') { throw "BL 锁状态异常：ro.boot.flash.locked=$locked" }
if ($state -ne 'orange') { Write-Warning "当前 verifiedbootstate=$state；已解锁设备通常为 orange。" }

if ($CheckRoot) {
    $rootOutput = (& $Adb -s $serial shell 'su -c id' 2>&1 | Out-String).Trim()
    Write-Output "ROOT_CHECK: $rootOutput"
    if ($LASTEXITCODE -ne 0 -or $rootOutput -notmatch 'uid=0\(root\)') {
        throw '未获得 root。请确认 Magisk 超级用户页已允许 Shell。'
    }
    $magiskVersion = (& $Adb -s $serial shell 'su -c "magisk -v"' 2>&1 | Out-String).Trim()
    Write-Output "MAGISK_VERSION: $magiskVersion"
}

Write-Output 'VERIFY_OK：设备、系统版本、开机状态和 BL 状态符合记录。'
