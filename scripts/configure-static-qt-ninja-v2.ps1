$ErrorActionPreference = 'Continue'
$src = 'C:\QtStatic\qt-everywhere-src-6.12.0'
$build = 'C:\QtStatic\build-ninja'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$ninjaDir = 'C:\Espressif\tools\ninja\1.12.1'
$log = 'C:\QtStatic\configure-ninja2.log'

$cleanPath = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$env:PATH = "$ninjaDir;$cleanPath"
$env:CPLUS_INCLUDE_PATH = ''
$env:C_INCLUDE_PATH = ''
$env:CMAKE_GENERATOR = 'Ninja'

Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $build | Out-Null

# 把参数写进一个 bat 文件，规避 PowerShell -> cmd 的变量展开问题
$bat = @"
@echo off
call "$vsdev" -arch=x64
cd /d "$build"
call "$src\configure.bat" -static -static-runtime -release -prefix C:\QtStatic\install -opensource -confirm-license -nomake tests -nomake examples -nomake benchmarks -no-icu -qt-zlib -qt-libpng -qt-libjpeg -qt-freetype -qt-pcre -qt-harfbuzz -no-feature-qdbus -no-feature-dbus
"@
$batFile = 'C:\QtStatic\do_configure.bat'
[System.IO.File]::WriteAllText($batFile, $bat)

& cmd /c $batFile > $log 2>&1
Write-Output "exit=$LASTEXITCODE log=$log"
Get-Content $log -Tail 20 | Out-String
