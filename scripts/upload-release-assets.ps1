$ErrorActionPreference = 'Stop'
$token = ("protocol=https`nhost=github.com`n`n" | git -c credential.interactive=never credential fill 2>$null | Out-String)
if ($token -match 'password=([^\r\n]+)') { $token = $Matches[1].Trim() }
$headers = @{
    Authorization = "Bearer $token"
    Accept = 'application/vnd.github+json'
    'User-Agent' = 'dsh-release'
}
$uploadUrl = 'https://uploads.github.com/repos/WallfacingLogic/PeriodicTable-Pro/releases/458183418/assets'

$assets = @(
    @{ path = 'dist\PeriodicTable-1.0.2-linux-x64.tar.gz'; name = 'PeriodicTable-1.0.2-linux-x64.tar.gz'; type = 'application/gzip' },
    @{ path = 'dist\periodictable-pro_1.0.2_amd64.deb'; name = 'periodictable-pro_1.0.2_amd64.deb'; type = 'application/vnd.debian.binary-package' },
    @{ path = 'dist\SHA256SUMS-v102.txt'; name = 'SHA256SUMS.txt'; type = 'text/plain' }
)

foreach ($a in $assets) {
    $full = Join-Path (Get-Location) $a.path
    if (-not (Test-Path $full)) { Write-Output "MISSING $full"; continue }
    $bytes = [System.IO.File]::ReadAllBytes($full)
    $uri = "$uploadUrl`?name=$($a.name)"
    try {
        $r = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -ContentType $a.type -Body $bytes -TimeoutSec 180
        Write-Output "OK $($a.name) size=$($r.size) state=$($r.state)"
    } catch {
        Write-Output "FAIL $($a.name): $($_.Exception.Message)"
        if ($_.ErrorDetails.Message) { Write-Output $_.ErrorDetails.Message }
    }
}
