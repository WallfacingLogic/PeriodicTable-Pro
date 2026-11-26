$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path
$srcExe = 'C:\QtStatic\app-build\PeriodicTable.exe'
$dist = Join-Path $root 'dist'
$pkgDir = Join-Path $dist 'PeriodicTable-v1.0.3-win64-static'
$pfx = Join-Path $root 'PeriodicTable.pfx'
$signtool = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe'
$finalExe = Join-Path $pkgDir 'PeriodicTable.exe'

New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
Copy-Item $srcExe $finalExe -Force

Write-Output '=== signing ==='
& $signtool sign /f $pfx /p 123456 /tr 'http://timestamp.digicert.com' /td sha256 /fd sha256 $finalExe 2>&1 | Out-String
Write-Output '=== verify signature (informational; self-signed chain may be untrusted) ==='
try { & $signtool verify /pa $finalExe 2>&1 | Out-String } catch { Write-Output 'verify skipped (self-signed)' }

Write-Output '=== sha256 ==='
$h = (Get-FileHash $finalExe -Algorithm SHA256).Hash
Write-Output $h
$sizeMB = [math]::Round((Get-Item $finalExe).Length/1MB, 2)
Write-Output "SIZE_MB=$sizeMB"
[System.IO.File]::WriteAllText((Join-Path $pkgDir 'SHA256.txt'), "PeriodicTable.exe  SHA256=$h`nSize=$sizeMB MB`n")

Write-Output '=== compress to 7z ==='
$archive = Join-Path $dist 'PeriodicTable-v1.0.3-win64-static.7z'
$7z = 'C:\Program Files\7-Zip\7z.exe'
Remove-Item -Force $archive -ErrorAction SilentlyContinue
& $7z a -t7z -mx=9 $archive $finalExe 2>&1 | Select-Object -Last 5 | Out-String
Write-Output "ARCHIVE=$archive $([math]::Round((Get-Item $archive).Length/1MB,2))MB"
