$ErrorActionPreference = 'Continue'
$src = (Get-Location).Path
$build = 'C:\QtStatic\app-build'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$env:PATH = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$log = 'C:\QtStatic\app-build.log'

Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $build | Out-Null
Copy-Item (Join-Path $src 'CMakeLists-static.txt') "$build\CMakeLists.txt"
foreach ($f in @('main.cpp','mainwindow.cpp','mainwindow.h','elementdata.cpp','elementdata.h','periodictablewidget.cpp','periodictablewidget.h','elementdetailpanel.cpp','elementdetailpanel.h','glassstyle.cpp','glassstyle.h','titlebar.cpp','titlebar.h','resources.qrc')) {
    Copy-Item (Join-Path $src $f) "$build\$f"
}
New-Item -ItemType Directory -Force -Path "$build\resources" | Out-Null
Copy-Item (Join-Path $src 'resources\*') "$build\resources\" -Recurse -Force

$qtdir = 'C:\QtStatic\build-static\qtbase'
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && cmake -S . -B . -G `"NMake Makefiles`" -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=`"$qtdir`" -DSTATIC_QT_PLUGINS=ON && cmake --build . --config Release --parallel 4"
Write-Output "=== configuring & building static app (src=$src) ==="
& cmd /c $cmd > $log 2>&1
Write-Output "exit=$LASTEXITCODE log=$log"
Get-Content $log -Tail 40 | Out-String
