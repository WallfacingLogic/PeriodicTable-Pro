$ErrorActionPreference = 'Continue'
$src = 'C:\QtStatic\qt-everywhere-src-6.12.0'
$build = 'C:\QtStatic\build-static'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$log = 'C:\QtStatic\configure-debug.log'

$cleanPath = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$env:PATH = $cleanPath
$env:CPLUS_INCLUDE_PATH = ''
$env:C_INCLUDE_PATH = ''

$args2 = '-static -static-runtime -release -prefix C:\QtStatic\install -opensource -confirm-license -nomake tests -nomake examples -nomake benchmarks -no-icu -qt-zlib -qt-libpng -qt-libjpeg -qt-freetype -qt-pcre -qt-harfbuzz -no-feature-qdbus -no-feature-dbus'
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && `"$src\configure.bat`" $args2"
& cmd /c $cmd > $log 2>&1
Write-Output "exit=$LASTEXITCODE log=$log"
