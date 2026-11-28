param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path,
    [string]$OutputRoot = ""
)

$ErrorActionPreference = "Stop"

$appName = "Workshop Management System"
$releaseSource = Join-Path $ProjectRoot "build\windows\x64\runner\Release"

if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path $ProjectRoot "dist"
}

$portableRoot = Join-Path $OutputRoot $appName

if (-not (Test-Path $releaseSource)) {
    throw "Release build not found at: $releaseSource. Run 'flutter build windows --release' first."
}

if (Test-Path $portableRoot) {
    Remove-Item -LiteralPath $portableRoot -Recurse -Force
}

New-Item -ItemType Directory -Path $portableRoot -Force | Out-Null

Copy-Item -Path (Join-Path $releaseSource "*") -Destination $portableRoot -Recurse -Force

$dataDirectories = @(
    "data",
    "data\backups",
    "data\exports",
    "data\logs"
)

foreach ($dir in $dataDirectories) {
    New-Item -ItemType Directory -Path (Join-Path $portableRoot $dir) -Force | Out-Null
}

Copy-Item -LiteralPath (Join-Path $ProjectRoot "README.md") -Destination (Join-Path $portableRoot "README.md") -Force

Write-Host "Portable package created at: $portableRoot"
