#!/usr/bin/env pwsh
# Windows 静态发布一条龙：配置 + 编译 + 签名 + 打包
# 用法: .\packaging\windows\release-windows.ps1 [-Version "1.0.5"] [-Sign]
param(
    [string]$Version = "1.0.5",
    [switch]$Sign
)
$ErrorActionPreference = "Stop"
cd "$PSScriptRoot\..\.."

Write-Host "=== 1. 配置静态构建 ==="
$buildDir = "build-release"
if (Test-Path $buildDir) { Remove-Item $buildDir -Recurse -Force }
& cmd /c "`"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvarsall.bat`" x64 && cmake -B $buildDir -DSTATIC_QT=ON -DCMAKE_PREFIX_PATH=C:\QtStatic\install -DCMAKE_BUILD_TYPE=Release"
if ($LASTEXITCODE -ne 0) { throw "cmake configure failed" }

Write-Host "=== 2. 编译 Release ==="
& cmd /c "`"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvarsall.bat`" x64 && cmake --build $buildDir --config Release --parallel"
if ($LASTEXITCODE -ne 0) { throw "build failed" }
$exe = "$buildDir\Release\PeriodicTable.exe"
if (!(Test-Path $exe)) { throw "exe not found: $exe" }

Write-Host "=== 3. 签名（可选）==="
if ($Sign) {
    $signtool = "C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe"
    & $signtool sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /a $exe
    if ($LASTEXITCODE -ne 0) { throw "sign failed" }
}

Write-Host "=== 4. 打包 ==="
$distDir = "dist\PeriodicTable-$Version-win64-static"
if (Test-Path $distDir) { Remove-Item $distDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $distDir | Out-Null
Copy-Item $exe "$distDir\PeriodicTable.exe"
# 版本信息
$size = (Get-Item $exe).Length / 1MB
"PeriodicTable Pro $Version — 静态单文件 ($([math]::Round($size,1)) MB)，零依赖" | Out-File "$distDir\README.txt" -Encoding UTF8
Compress-Archive -Path "$distDir\*" -DestinationPath "dist\PeriodicTable-$Version-win64-static.zip" -Force

Write-Host "RELEASE DONE:"
Write-Host "  $distDir\PeriodicTable.exe"
Write-Host "  dist\PeriodicTable-$Version-win64-static.zip"
