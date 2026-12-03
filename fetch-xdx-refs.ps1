# Extracts BepInEx/core from the latest BepInXDX IL2CPP release into lib/xdx for the BepInXDX build.
# The interop references in lib/xdx/BepInEx/interop are committed because no release ships them.
param(
    [string]$Repository = 'SP-Tushonka/BepInXDX'
)

$ErrorActionPreference = 'Stop'

# Anonymous API calls share a small rate limit per IP, which CI runners hit
$headers = @{}
if ($env:GH_TOKEN) {
    $headers.Authorization = "Bearer $env:GH_TOKEN"
}

# Nightlies built from the same commit share created_at, which is what the API sorts by
$releases = Invoke-RestMethod -Headers $headers -Uri "https://api.github.com/repos/$Repository/releases?per_page=20"
$release = $releases | Sort-Object { [DateTime]$_.published_at } -Descending | Select-Object -First 1
$asset = $release.assets | Where-Object name -like 'BepInXDX-Unity.IL2CPP-win-x64-*.zip' | Select-Object -First 1
if (-not $asset) {
    throw "Release $($release.tag_name) has no Unity.IL2CPP win-x64 zip"
}

$archive = Join-Path ([IO.Path]::GetTempPath()) $asset.name
$extracted = Join-Path ([IO.Path]::GetTempPath()) "bepinxdx-$($release.tag_name)"
Invoke-WebRequest -Headers $headers -Uri $asset.browser_download_url -OutFile $archive
Remove-Item $extracted -Recurse -Force -ErrorAction SilentlyContinue
Expand-Archive $archive $extracted

$out = Join-Path $PSScriptRoot "lib/xdx/BepInEx/core"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
New-Item $out -ItemType Directory -Force | Out-Null
Copy-Item (Join-Path $extracted "BepInEx/core/*") $out -Recurse

Write-Host "BepInXDX core from $($release.tag_name) extracted to $out"
