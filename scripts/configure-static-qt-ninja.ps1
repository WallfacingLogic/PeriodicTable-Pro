$ErrorActionPreference = 'Continue'
$src = 'C:\QtStatic\qt-everywhere-src-6.12.0'
$build = 'C:\QtStatic\build-ninja'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$ninjaDir = 'C:\Espressif\tools\ninja\1.12.1'
$log = 'C:\QtStatic\configure-ninja.log'

# 清理 MSYS 污染，加入 ninja
$cleanPath = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$env:PATH = "$ninjaDir;$cleanPath"
$env:CPLUS_INCLUDE_PATH = ''
$env:C_INCLUDE_PATH = ''
$env:CMAKE_GENERATOR = 'Ninja'

Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $build | Out-Null

# -G Ninja 让 configure 使用 ninja 生成器，后续可 --parallel 全速编译
$args2 = '-static -static-runtime -release -prefix C:\QtStatic\install -opensource -confirm-license -nomake tests -nomake examples -nomake benchmarks -no-icu -qt-zlib -qt-libpng -qt-libjpeg -qt-freetype -qt-pcre -qt-harfbuzz -no-feature-qdbus -no-feature-dbus'
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && `"$src\configure.bat`" $args2"
Write-Output "=== configure with Ninja (full Qt) ==="
& cmd /c $cmd > $log 2>&1
Write-Output "exit=$LASTEXITCODE log=$log"
Get-Content $log -Tail 25 | Out-String
