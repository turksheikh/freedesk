# ========================================
# FreeDesk Package Builder
# Usage: .\package.ps1 [-ServerIP "x.x.x.x"]
# Output: dist\FreeDesk-Setup.zip
# ========================================
param(
    [string]$ServerIP = "localhost"
)

$ErrorActionPreference = "Stop"
$ScriptDir = $PSScriptRoot
$DistDir = "$ScriptDir\dist"
$PackageDir = "$DistDir\FreeDesk"
$Version = "1.0.0"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  FreeDesk Package Builder v$Version" -ForegroundColor Cyan
Write-Host "  Server: $ServerIP" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Remove-Item -LiteralPath $DistDir -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path "$PackageDir\app" -Force | Out-Null

Write-Host "[1/3] Building Flutter app..." -ForegroundColor Yellow
Push-Location $ScriptDir
flutter clean 2>$null | Out-Null

if ($ServerIP -ne "localhost") {
    $configFile = "$ScriptDir\lib\config.dart"
    $content = Get-Content $configFile -Raw
    $content = $content -replace "static const String apiBase = .*", "static const String apiBase = 'http://$ServerIP`:3001/api';"
    $content = $content -replace "static const String wsUrl = .*", "static const String wsUrl = 'http://$ServerIP`:3001';"
    $content = $content -replace "static const String idServer = .*", "static const String idServer = '$ServerIP';"
    Set-Content $configFile $content -NoNewline
    Write-Host "  Configured for server: $ServerIP" -ForegroundColor White
}

flutter pub get | Out-Null
flutter build windows
if ($LASTEXITCODE -ne 0) {
    Write-Host "BUILD FAILED. Run: flutter doctor -v" -ForegroundColor Red
    Pop-Location
    exit 1
}
Pop-Location

Write-Host "[2/3] Packaging..." -ForegroundColor Yellow
$BuildDir = "$ScriptDir\build\windows\x64\runner\Release"
Get-ChildItem -Path $BuildDir -Recurse | ForEach-Object {
    $rel = $_.FullName.Substring($BuildDir.Length + 1)
    $dest = "$PackageDir\app\$rel"
    $destDir = Split-Path $dest -Parent
    if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
    Copy-Item -LiteralPath $_.FullName -Destination $dest -Force
}

Copy-Item -LiteralPath "$ScriptDir\setup.bat" -Destination $PackageDir -Force

@"
FreeDesk v$Version - Enterprise Remote Desktop Client

INSTALL:
1. Extract this folder anywhere
2. Double-click setup.bat
3. FreeDesk installs and launches automatically

SERVER: $ServerIP
"@ | Set-Content "$PackageDir\README.txt"

Write-Host "[3/3] Creating ZIP..." -ForegroundColor Yellow
Compress-Archive -Path "$PackageDir\*" -DestinationPath "$DistDir\FreeDesk-Setup.zip" -Force
$size = [math]::Round((Get-Item "$DistDir\FreeDesk-Setup.zip").Length / 1MB, 1)

Remove-Item -LiteralPath $PackageDir -Recurse -Force

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  PACKAGE READY" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  File:  $DistDir\FreeDesk-Setup.zip ($size MB)" -ForegroundColor Green
Write-Host ""
Write-Host "  Give this file to users. They:" -ForegroundColor White
Write-Host "    1. Extract anywhere" -ForegroundColor White
Write-Host "    2. Double-click setup.bat" -ForegroundColor White
Write-Host "    3. FreeDesk installs and opens" -ForegroundColor White
Write-Host ""