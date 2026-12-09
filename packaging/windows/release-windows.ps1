#!/usr/bin/env pwsh
# Windows 静态发布：配置 + 编译 + 打包
# 用法: .\packaging\windows\release-windows.ps1 [-Version "1.0.6"] [-Sign]
#
# 前置：
#   - 静态 Qt kit: C:\QtStatic\Qt\6.12.0\msvc2019_64
#   - Visual Studio Build Tools（vsdevcmd.bat 能定位到）
#   - 构建目录必须 ASCII：link.exe 在中文路径下写 PDB 会 LNK1201
param(
    [string]$Version = "1.0.6",
    [switch]$Sign
)
$ErrorActionPreference = "Stop"
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$buildDir = "C:\pt-build\win"
$qtDir = "C:\QtStatic\Qt\6.12.0\msvc2019_64"

if (-not (Test-Path $qtDir)) { throw "静态 Qt 不存在: $qtDir" }

Write-Host "=== 1. 配置（静态 Qt + /MT 静态 CRT）==="
if (Test-Path $buildDir) { Remove-Item $buildDir -Recurse -Force }
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" `
        -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 `
        -property installationPath
if (-not $vs) { throw "找不到带 C++ 工具链的 Visual Studio" }
$devcmd = Join-Path $vs "Common7\Tools\VsDevCmd.bat"
if (-not (Test-Path $devcmd)) { throw "找不到 VsDevCmd.bat: $devcmd" }

& cmd /c "`"$devcmd`" -arch=amd64 -host_arch=amd64 && cmake -S `"$repo`" -B `"$buildDir`" -G `"NMake Makefiles`" -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=`"$qtDir`" -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded"
if ($LASTEXITCODE -ne 0) { throw "cmake configure 失败" }

Write-Host "=== 2. 编译 ==="
& cmd /c "`"$devcmd`" -arch=amd64 -host_arch=amd64 && cmake --build `"$buildDir`" --config Release --parallel"
if ($LASTEXITCODE -ne 0) { throw "编译失败" }

$exe = Join-Path $buildDir "PeriodicTable.exe"
if (-not (Test-Path $exe)) { throw "找不到产物: $exe" }

Write-Host "=== 3. 签名（可选）==="
if ($Sign) {
    $signtool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin" -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
                Where-Object { $_.FullName -match 'x64' } | Select-Object -First 1
    if (-not $signtool) { throw "找不到 signtool.exe" }
    & $signtool.FullName sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /a $exe
    if ($LASTEXITCODE -ne 0) { throw "签名失败" }
}

Write-Host "=== 4. 打包 ==="
$dist = Join-Path $repo "dist"
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$outExe = Join-Path $dist "PeriodicTable-$Version-win64-static.exe"
Copy-Item $exe $outExe -Force
$zip = Join-Path $dist "PeriodicTable-$Version-win64-static.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $outExe -DestinationPath $zip -Force

$sizeMB = [math]::Round((Get-Item $outExe).Length / 1MB, 1)
Write-Host ""
Write-Host "发布完成（$sizeMB MB 单文件，零依赖）:"
Write-Host "  $outExe"
Write-Host "  $zip"
Write-Host ""
Write-Host "SHA256:"
Write-Host "  $((Get-FileHash $outExe -Algorithm SHA256).Hash)"
