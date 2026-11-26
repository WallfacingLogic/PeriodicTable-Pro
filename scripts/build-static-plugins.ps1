$ErrorActionPreference = 'Continue'
$build = 'C:\QtStatic\build-static'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$env:PATH = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$log = 'C:\QtStatic\build-plugins.log'

# 静态平台插件：qwindows 必须静态链进 exe；offscreen/minimal 便于无显示器测试
$targets = 'QWindowsIntegrationPlugin QOffscreenIntegrationPlugin QMinimalIntegrationPlugin'
$cmd = "call `"$vsdev`" -arch=x64 >nul && cd /d `"$build`" && cmake --build . --config Release --parallel 4 --target $targets"
Write-Output "=== building plugins: $targets ==="
& cmd /c $cmd > $log 2>&1
Write-Output "exit=$LASTEXITCODE log=$log"
Get-Content $log -Tail 15 | Out-String
