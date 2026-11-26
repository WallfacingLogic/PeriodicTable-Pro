$ErrorActionPreference = 'Stop'
$src = 'C:\QtStatic\qt-everywhere-src-6.12.0'
$build = 'C:\QtStatic\build-static'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'

# 关键：从 PATH 剥离 MSYS2，避免其 ucrt64 头文件污染 MSVC 编译
$cleanPath = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$env:PATH = $cleanPath
$env:CPLUS_INCLUDE_PATH = ''
$env:C_INCLUDE_PATH = ''
Write-Output "PATH cleaned (msys removed): $($env:PATH -match 'msys64' -join ',')"

# 删除旧 build 目录，从头 configure
Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $build | Out-Null

$args2 = '-static -static-runtime -release -prefix C:\QtStatic\install -opensource -confirm-license -nomake tests -nomake examples -nomake benchmarks -no-icu -qt-zlib -qt-libpng -qt-libjpeg -qt-freetype -qt-pcre -qt-harfbuzz -no-feature-qdbus -no-feature-dbus'
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && `"$src\configure.bat`" $args2"
Write-Output "=== configure (clean PATH) ==="
& cmd /c $cmd 2>&1 | Select-Object -Last 50 | Out-String
if ($LASTEXITCODE -ne 0) { throw "configure failed" }
Write-Output '=== CONFIGURE DONE ==='
