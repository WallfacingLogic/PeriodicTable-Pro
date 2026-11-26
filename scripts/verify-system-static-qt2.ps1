$ErrorActionPreference = 'Continue'
$srcRoot = (Get-Location).Path
$asciiSrc = 'C:\QtStatic\verify-src'
$build = 'C:\QtStatic\app-system-build'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$ninjaDir = 'C:\Espressif\tools\ninja\1.12.1'
$log = 'C:\QtStatic\app-system-build2.log'
$prefix = [Environment]::GetEnvironmentVariable('CMAKE_PREFIX_PATH','User')

Remove-Item -Recurse -Force $asciiSrc, $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $asciiSrc | Out-Null
# 只复制源码文件，避免中文路径进入 bat
foreach ($f in @('CMakeLists.txt','main.cpp','mainwindow.cpp','mainwindow.h','elementdata.cpp','elementdata.h','periodictablewidget.cpp','periodictablewidget.h','elementdetailpanel.cpp','elementdetailpanel.h','glassstyle.cpp','glassstyle.h','titlebar.cpp','titlebar.h','resources.qrc')) {
    Copy-Item (Join-Path $srcRoot $f) (Join-Path $asciiSrc $f)
}
New-Item -ItemType Directory -Force -Path "$asciiSrc\resources" | Out-Null
Copy-Item (Join-Path $srcRoot 'resources\*') "$asciiSrc\resources\" -Recurse -Force
New-Item -ItemType Directory -Force -Path $build | Out-Null

$bat = @"
@echo off
call "$vsdev" -arch=x64
set PATH=$ninjaDir;%PATH%
set CMAKE_PREFIX_PATH=$prefix
cd /d $build
cmake -G Ninja -DSTATIC_QT=ON -DCMAKE_BUILD_TYPE=Release $asciiSrc
if errorlevel 1 exit /b 1
cmake --build . --parallel 8
"@
$batFile = 'C:\QtStatic\do_app_system2.bat'
[System.IO.File]::WriteAllText($batFile, $bat, [System.Text.Encoding]::ASCII)

& cmd /c $batFile > $log 2>&1
Write-Output "BUILD_EXIT=$LASTEXITCODE log=$log"
Get-Content $log -Tail 12 | Out-String
$exe = Join-Path $build 'PeriodicTable.exe'
if (Test-Path $exe) { $i=Get-Item $exe; Write-Output "OK_EXE size=$([math]::Round($i.Length/1MB,2))MB" } else { 'NO EXE' }
