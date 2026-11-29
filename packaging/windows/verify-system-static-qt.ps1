$ErrorActionPreference = 'Continue'
# 从注册表读取用户级 CMAKE_PREFIX_PATH，模拟新终端环境
$prefix = [Environment]::GetEnvironmentVariable('CMAKE_PREFIX_PATH','User')
Write-Output "CMAKE_PREFIX_PATH from system = $prefix"
$src = (Get-Location).Path
$build = 'C:\QtStatic\app-system-build'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$ninjaDir = 'C:\Espressif\tools\ninja\1.12.1'
$log = 'C:\QtStatic\app-system-build.log'

Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $build | Out-Null

$bat = @"
@echo off
call "$vsdev" -arch=x64
set PATH=$ninjaDir;%PATH%
set CMAKE_PREFIX_PATH=$prefix
cd /d "$build"
cmake -G Ninja -DSTATIC_QT=ON -DCMAKE_BUILD_TYPE=Release "$src"
cmake --build . --parallel 8
"@
$batFile = 'C:\QtStatic\do_app_system.bat'
[System.IO.File]::WriteAllText($batFile, $bat, [System.Text.Encoding]::GetEncoding(936))

& cmd /c $batFile > $log 2>&1
Write-Output "BUILD_EXIT=$LASTEXITCODE log=$log"
Select-String -Path $log -Pattern 'Built target|error|FAILED|STATIC|Linking' | Select-Object -Last 10 | Out-String
Write-Output '=== exe ==='
$exe = Join-Path $build 'PeriodicTable.exe'
if (Test-Path $exe) { $i=Get-Item $exe; Write-Output "OK size=$([math]::Round($i.Length/1MB,2))MB" } else { 'NO EXE' }
