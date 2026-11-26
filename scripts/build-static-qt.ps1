$ErrorActionPreference = 'Stop'

# Qt 6.12 静态编译（仅 qtbase：Core/Gui/Widgets 足够本项目）
# 目标：单个 exe，零 DLL、零 VC++ 运行库依赖
$src = 'C:\QtStatic\qt-everywhere-src-6.12.0'
$build = 'C:\QtStatic\build-static'
$prefix = 'C:\QtStatic\install'

if (-not (Test-Path "$src\configure.bat")) { throw "Qt source not found at $src" }
New-Item -ItemType Directory -Force -Path $build | Out-Null

$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
if (-not (Test-Path $vsdev)) { throw "VsDevCmd.bat not found" }

# 关键：-static -static-runtime 实现真正零依赖单 exe
$configureArgs = @(
    '-static', '-static-runtime', '-release',
    '-prefix', $prefix,
    '-opensource', '-confirm-license',
    '-nomake', 'tests', '-nomake', 'examples', '-nomake', 'tools',
    '-no-icu',
    '-qt-zlib', '-qt-libpng', '-qt-libjpeg', '-qt-freetype', '-qt-pcre', '-qt-harfbuzz',
    '-no-feature-qdbus', '-no-feature-dbus'
) -join ' '

Write-Output "=== configure args ==="
Write-Output $configureArgs
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && `"$src\configure.bat`" $configureArgs"
& cmd /c $cmd 2>&1 | Tee-Object -FilePath "$build\configure.log"
if ($LASTEXITCODE -ne 0) { throw "configure failed; see $build\configure.log" }

Write-Output "=== build (1-3 hours, log: $build\build.log) ==="
& cmd /c "call `"$vsdev`" -arch=x64 >nul && cmake --build `"$build`" --config Release --parallel 8" 2>&1 | Tee-Object -FilePath "$build\build.log"
if ($LASTEXITCODE -ne 0) { throw "build failed; see $build\build.log" }

Write-Output "=== install ==="
& cmd /c "call `"$vsdev`" -arch=x64 >nul && cmake --install `"$build`" --config Release" 2>&1 | Tee-Object -FilePath "$build\install.log"
if ($LASTEXITCODE -ne 0) { throw "install failed; see $build\install.log" }
Write-Output "=== STATIC QT READY at $prefix ==="
