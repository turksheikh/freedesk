# FreeDesk — Start Development Environment
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  FreeDesk Dev Environment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

$Root = Split-Path $PSScriptRoot -Parent

Write-Host "[1/2] Starting Docker services..." -ForegroundColor Yellow
Push-Location $Root
docker compose up -d
Pop-Location

Write-Host "[2/2] Starting backend + Flutter client..." -ForegroundColor Yellow
Start-Sleep -Seconds 3

$backendDir = Join-Path $Root "backend"
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd `"$backendDir`"; npm run dev"

Start-Sleep -Seconds 3

$clientDir = Join-Path $Root "freedesk-client"
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd `"$clientDir`"; flutter run -d windows"

Write-Host ""
Write-Host "Dashboard: http://localhost:3001" -ForegroundColor Green
Write-Host "Server key: mNEBXua95gRjsKi5pUPIqTIGY7LJ0CyzhweKwlYn27E=" -ForegroundColor White