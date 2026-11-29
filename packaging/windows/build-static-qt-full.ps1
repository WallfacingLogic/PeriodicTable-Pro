$ErrorActionPreference = 'Continue'
$build = 'C:\QtStatic\build-ninja'
$vsdev = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat'
$ninjaDir = 'C:\Espressif\tools\ninja\1.12.1'
$log = 'C:\QtStatic\build-full.log'

$cleanPath = ($env:PATH -split ';' | Where-Object { $_ -notmatch 'msys64' }) -join ';'
$env:PATH = "$ninjaDir;$cleanPath"
$env:CPLUS_INCLUDE_PATH = ''
$env:C_INCLUDE_PATH = ''

$bat = @"
@echo off
call "$vsdev" -arch=x64
cd /d "$build"
cmake --build . --parallel 8
"@
$batFile = 'C:\QtStatic\do_build_full.bat'
[System.IO.File]::WriteAllText($batFile, $bat)

Write-Output '=== building FULL static Qt (44 modules, 1-3 hours) ==='
& cmd /c $batFile > $log 2>&1
Write-Output "BUILD_EXIT=$LASTEXITCODE log=$log"
Get-Content $log -Tail 30 | Out-String
