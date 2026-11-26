$ErrorActionPreference = 'Stop'
$srcDir = 'C:\QtStatic'
New-Item -ItemType Directory -Force -Path $srcDir | Out-Null
$archive = Join-Path $srcDir 'qt-everywhere-src-6.12.0.zip'
$url = 'https://download.qt.io/official_releases/qt/6.12/6.12.0/single/qt-everywhere-src-6.12.0.zip'
if (Test-Path $archive) {
    Write-Output "ALREADY EXISTS: $archive $((Get-Item $archive).Length) bytes"
} else {
    Write-Output "Downloading $url"
    $wc = New-Object System.Net.WebClient
    $wc.DownloadFile($url, $archive)
    Write-Output "DONE $((Get-Item $archive).Length) bytes"
}
