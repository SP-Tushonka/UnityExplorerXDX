# Extracts BepInEx/core and BepInEx/interop from the client's module package into lib/xdx for the BepInXDX build.
# Source is a base URL that serves <client version>.7z, a folder holding that file, or the .7z itself.
param(
    [string]$Source = $env:MODULE_PACKAGE,
    [string]$ClientVersion = (Get-Content "$PSScriptRoot/xdx-client-version.txt" -Raw).Trim()
)

$ErrorActionPreference = 'Stop'

if (-not $Source) {
    throw "No module package source. Pass -Source or set MODULE_PACKAGE."
}

$sevenZip = Get-Command 7z -ErrorAction SilentlyContinue
$sevenZip = if ($sevenZip) { $sevenZip.Source } else { Join-Path $env:ProgramFiles "7-Zip/7z.exe" }

if ($Source -match '^https?://') {
    $archive = Join-Path ([IO.Path]::GetTempPath()) "$ClientVersion.7z"
    Invoke-WebRequest -Uri "$($Source.TrimEnd('/'))/$ClientVersion.7z" -OutFile $archive
}
elseif (Test-Path $Source -PathType Container) {
    $archive = Join-Path $Source "$ClientVersion.7z"
}
else {
    $archive = $Source
}

if (-not (Test-Path $archive)) {
    throw "Module package not found at $archive"
}

$out = Join-Path $PSScriptRoot "lib/xdx"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
& $sevenZip x $archive "-o$out" "BepInEx\core\*" "BepInEx\interop\*" -y | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "7-Zip failed with exit code $LASTEXITCODE"
}

Write-Host "BepInXDX references for client $ClientVersion extracted to $out"
