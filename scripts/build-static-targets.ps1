$ErrorActionPreference = 'Continue'
$build = 'C:\QtStatic\build-static'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$env:PATH = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$log = 'C:\QtStatic\build-targets.log'

# 只构建本项目需要的三个库：Core / Gui / Widgets（及其依赖）
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && cmake --build . --config Release --parallel 4 --target Core Gui Widgets"
Write-Output "=== building Core Gui Widgets ==="
& cmd /c $cmd > $log 2>&1
Write-Output "exit=$LASTEXITCODE log=$log"
