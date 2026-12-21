# Generate manifest from a signed release APK. Does not publish or sign.
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$ApkPath,
  [Parameter(Mandatory = $true)][string]$PackageName,
  [Parameter(Mandatory = $true)][int]$VersionCode,
  [Parameter(Mandatory = $true)][string]$VersionName,
  [string]$ReleaseNotes = "Исправления и улучшения",
  [int]$MinSdk = 27,
  [string]$OutputPath = "update.json"
)
$ErrorActionPreference = 'Stop'
if ($VersionCode -lt 1) { throw 'VersionCode must be positive.' }
if ($MinSdk -lt 1) { throw 'MinSdk must be positive.' }
if ($VersionName -notmatch '^\d+\.\d+\.\d+([-.][A-Za-z0-9.]+)?$') { throw 'VersionName must look like 1.2.3.' }
if ($PackageName -notmatch '^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)+$') { throw 'PackageName must be a valid application ID.' }
$apk = Get-Item -LiteralPath $ApkPath -ErrorAction Stop
if ($apk.Extension -ne '.apk' -or $apk.Length -lt 100000) { throw 'Expected a non-empty signed .apk file.' }
$hash = (Get-FileHash -LiteralPath $apk.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
$tag = 'v' + $VersionName
$encodedName = [uri]::EscapeDataString($apk.Name)
$url = "https://github.com/provoda231092/BOX-Drive-Releases/releases/download/$tag/$encodedName"
$manifest = [ordered]@{
  schema = 1
  channel = 'stable'
  packageName = $PackageName
  versionCode = $VersionCode
  versionName = $VersionName
  minSdk = $MinSdk
  apkUrl = $url
  apkSizeBytes = $apk.Length
  sha256 = $hash
  mandatory = $false
  releaseNotes = $ReleaseNotes
}
$json = $manifest | ConvertTo-Json -Depth 4
$path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
[System.IO.File]::WriteAllText($path, $json + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Generated: $path"
Write-Host "SHA256: $hash"
Write-Host 'VERIFY first: packageName/versionCode/minSdk/signature using aapt/apksigner.'
Write-Host 'Only commit update.json AFTER publishing and testing the matching GitHub Release APK.'
