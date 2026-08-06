# RustDesk Client Setup Script
# This downloads and pre-configures RustDesk to use YOUR server
# Run this on any PC that should connect to your RustDesk server

$ServerIP = "localhost"
$ServerPort = "21116"
$ServerKey = "mNEBXua95gRjsKi5pUPIqTIGY7LJ0CyzhweKwlYn27E="
# For real deployment, replace localhost with your server's IP

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  RustDesk Hub Client Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$ClientDir = "$env:USERPROFILE\RustDeskHub"
New-Item -ItemType Directory -Force -Path $ClientDir | Out-Null

Write-Host "[1/3] Downloading RustDesk..." -ForegroundColor Yellow
$Url = "https://github.com/rustdesk/rustdesk/releases/download/1.3.8/rustdesk-1.3.8-x86_64.exe"
$ExePath = "$ClientDir\rustdesk.exe"

if (-not (Test-Path $ExePath)) {
    Invoke-WebRequest -Uri $Url -OutFile $ExePath -UseBasicParsing
    Write-Host "  Downloaded to $ExePath" -ForegroundColor Green
} else {
    Write-Host "  Already downloaded" -ForegroundColor Green
}

Write-Host "[2/3] Configuring server connection..." -ForegroundColor Yellow
$ConfigFile = @"
rendezvous_server = $ServerIP`:$ServerPort
key = $ServerKey
"@
Set-Content -Path "$ClientDir\RustDesk2.toml" -Value $ConfigFile
Write-Host "  Server: $ServerIP`:$ServerPort" -ForegroundColor Green
Write-Host "  Key:     $ServerKey" -ForegroundColor Green

Write-Host "[3/3] Creating launchers..." -ForegroundColor Yellow

# Desktop shortcut
$DesktopPath = [Environment]::GetFolderPath("Desktop")
$ShortcutFile = "$DesktopPath\RustDesk Hub.url"
$Shortcut = New-Object -ComObject WScript.Shell
$Link = $Shortcut.CreateShortcut("$ClientDir\RustDesk Hub.lnk")
$Link.TargetPath = $ExePath
$Link.Arguments = "--config `"$ClientDir\RustDesk2.toml`""
$Link.WorkingDirectory = $ClientDir
$Link.Description = "RustDesk Hub - Enterprise Remote Desktop"
$Link.Save()

Copy-Item -Path "$ClientDir\RustDesk Hub.lnk" -Destination $ShortcutFile -Force

# Batch launcher
@"
@echo off
start "" "$ExePath" --config "$ClientDir\RustDesk2.toml"
"@ | Set-Content -Path "$ClientDir\launch.bat"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Setup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Launch from: $ClientDir\launch.bat" -ForegroundColor White
Write-Host "  Desktop shortcut created" -ForegroundColor White
Write-Host ""
Write-Host "  After launching:" -ForegroundColor Yellow
Write-Host "  1. Note the 9-digit ID at the top" -ForegroundColor White
Write-Host "  2. Go to Settings > Security > Set a permanent password" -ForegroundColor White
Write-Host "  3. Add this device in your dashboard (localhost:3001)" -ForegroundColor White

Start-Process $ExePath -ArgumentList "--config `"$ClientDir\RustDesk2.toml`""
Write-Host "  Client launched!" -ForegroundColor Green