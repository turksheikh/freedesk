@echo off
title FreeDesk Setup
echo ========================================
echo   FreeDesk - Enterprise Remote Desktop
echo   Installing...
echo ========================================
echo.

set "INSTALLDIR=%LOCALAPPDATA%\Programs\FreeDesk"
set "STARTMENU=%APPDATA%\Microsoft\Windows\Start Menu\Programs\FreeDesk"
set "DESKTOP=%USERPROFILE%\Desktop"

echo [1/3] Copying files to %INSTALLDIR%...
mkdir "%INSTALLDIR%" 2>nul
xcopy /E /Y /Q "%~dp0app\*" "%INSTALLDIR%\"

echo [2/3] Creating shortcuts...
mkdir "%STARTMENU%" 2>nul

powershell -ExecutionPolicy Bypass -Command "$WshShell = New-Object -ComObject WScript.Shell; $Lnk = $WshShell.CreateShortcut('%STARTMENU%\FreeDesk.lnk'); $Lnk.TargetPath = '%INSTALLDIR%\freedesk_client.exe'; $Lnk.WorkingDirectory = '%INSTALLDIR%'; $Lnk.Description = 'FreeDesk - Enterprise Remote Desktop'; $Lnk.Save()"
powershell -ExecutionPolicy Bypass -Command "$WshShell = New-Object -ComObject WScript.Shell; $Lnk = $WshShell.CreateShortcut('%DESKTOP%\FreeDesk.lnk'); $Lnk.TargetPath = '%INSTALLDIR%\freedesk_client.exe'; $Lnk.WorkingDirectory = '%INSTALLDIR%'; $Lnk.Description = 'FreeDesk - Enterprise Remote Desktop'; $Lnk.Save()"

echo [3/3] Launching FreeDesk...
start "" "%INSTALLDIR%\freedesk_client.exe"

echo.
echo ========================================
echo   FreeDesk installed successfully!
echo   Check your Desktop and Start Menu.
echo ========================================
timeout /t 3 >nul