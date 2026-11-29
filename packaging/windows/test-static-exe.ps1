$ErrorActionPreference = 'Continue'
$exe = 'C:\QtStatic\app-build\PeriodicTable.exe'
$out = 'C:\Projects\C++\元素周期表\dist\static-test.png'
$env:QT_QPA_PLATFORM = 'offscreen'
$p = Start-Process -FilePath $exe -ArgumentList @('--size','1280x720','--screenshot',"`"$out`"") -PassThru -NoNewWindow -RedirectStandardError 'C:\QtStatic\run-stderr.log' -RedirectStandardOutput 'C:\QtStatic\run-stdout.log'
if (-not $p.WaitForExit(15000)) { Write-Output 'TIMEOUT - killing'; $p.Kill() } else { Write-Output "exitcode=$($p.ExitCode)" }
Write-Output '=== stdout ==='
if (Test-Path 'C:\QtStatic\run-stdout.log') { Get-Content 'C:\QtStatic\run-stdout.log' -Tail 5 | Out-String }
Write-Output '=== stderr ==='
if (Test-Path 'C:\QtStatic\run-stderr.log') { Get-Content 'C:\QtStatic\run-stderr.log' -Tail 10 | Out-String }
Write-Output '=== screenshot ==='
if (Test-Path $out) { $i = Get-Item $out; Write-Output "OK $([math]::Round($i.Length/1KB))KB $out" } else { Write-Output 'NO SCREENSHOT' }
