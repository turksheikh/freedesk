# FreeDesk — Enterprise Remote Desktop Client
# Built with Flutter Desktop for Windows

## Developer: Build distributable package (one command)

```powershell
cd "C:\Users\Hp zbook\Desktop\project\rustdesk-app\freedesk-client"

# Build for localhost (testing on your PC):
.\package.ps1

# Build for real server (give this to users):
.\package.ps1 -ServerIP "192.168.1.100"
```

**Output file:** `dist\FreeDesk-Setup.zip`

That's the ONLY file you give to users.

## End User: Install FreeDesk (3 clicks)

1. Extract `FreeDesk-Setup.zip` anywhere
2. Double-click `setup.bat`
3. FreeDesk opens — log in and use it

Done. No Flutter, no commands, no technical knowledge needed.

## End-to-end test flow

1. Register at `http://YOUR_IP:3001` (your dashboard)
2. Create two Employee users (e.g. alice@test.com, bob@test.com)
3. Grant device access between them in the Access page
4. Give `FreeDesk-Setup.zip` to both users
5. Each extracts → runs setup.bat → logs in
6. Alice sends request to Bob → Bob accepts → session starts

## Project structure
```
lib/
  main.dart              App entry + providers
  config.dart            Server connection settings
  screens/
    login_screen.dart    Branded login
    home_screen.dart     Devices, requests, session
  services/
    api_service.dart     HTTP client
    auth_service.dart    Login + token
    socket_service.dart  Real-time WebSocket
    rustdesk_engine.dart Downloads + manages RustDesk
```