[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RomDir
)

$ErrorActionPreference = 'Stop'

$RomDir = (Resolve-Path -LiteralPath $RomDir).Path
$batchPath = Join-Path $RomDir 'flash_all.bat'
$imagesDir = Join-Path $RomDir 'images'

if (-not (Test-Path -LiteralPath $batchPath -PathType Leaf)) {
    throw "未找到 flash_all.bat：$batchPath"
}
if (-not (Test-Path -LiteralPath $imagesDir -PathType Container)) {
    throw "未找到 images 目录：$imagesDir"
}

$lines = Get-Content -LiteralPath $batchPath
$activeLines = @($lines | Where-Object {
    $_ -notmatch '^\s*::' -and $_ -notmatch '^\s*REM\b'
})
$activeText = $activeLines -join "`n"

if ($activeText -notmatch 'houji') {
    throw '脚本没有 houji 机型校验，停止检查。'
}
if ($activeText -match '(?i)(oem\s+lock|flashing\s+lock|fastboot\s+lock|flash_all_lock)') {
    throw '脚本包含重新上锁相关命令，禁止按普通恢复流程执行。'
}

$required = @('boot.img', 'init_boot.img', 'super.img', 'abl.elf', 'vbmeta.img')
foreach ($name in $required) {
    $path = Join-Path $imagesDir $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "关键镜像缺失：$name"
    }
    $length = (Get-Item -LiteralPath $path).Length
    if ($length -le 0) { throw "关键镜像为空：$name" }
}

$references = @()
foreach ($line in $activeLines) {
    foreach ($match in [regex]::Matches($line, 'images[\\/]([A-Za-z0-9_.-]+)')) {
        $references += $match.Groups[1].Value
    }
}
$references = @($references | Sort-Object -Unique)
$missing = @()
foreach ($name in $references) {
    if (-not (Test-Path -LiteralPath (Join-Path $imagesDir $name) -PathType Leaf)) {
        $missing += $name
    }
}
if ($missing.Count -gt 0) {
    throw ("生效命令引用的镜像缺失：" + ($missing -join ', '))
}

$antiFile = Join-Path $imagesDir 'anti_version.txt'
if (Test-Path -LiteralPath $antiFile) {
    Write-Output ("ANTI_VERSION_FILE: " + (Get-Content -LiteralPath $antiFile -Raw).Trim())
}

Write-Output "ROM_DIR: $RomDir"
Write-Output "ACTIVE_IMAGE_REFERENCES: $($references.Count)"
Write-Output 'VALIDATE_OK：关键镜像和全部生效引用存在，未发现上锁命令。'
Write-Output '仍需在 Fastboot 中单独确认 product=houji、unlocked=yes 和 anti 版本。'
