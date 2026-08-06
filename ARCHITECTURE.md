# FreeDesk — Architecture & Development Guide

## 1. Product Overview

FreeDesk is an enterprise remote desktop platform built on RustDesk's open-source engine. It lets organizations give employees secure remote access to their office computers through a branded desktop application, without employees ever seeing the underlying RustDesk interface.

### Key Concepts

| Concept | Description |
|---------|-------------|
| **Dashboard** | Web admin panel for management staff only (manage users, devices, access, monitor sessions) |
| **Client App** | Branded FreeDesk desktop application employees install on their computers |
| **RustDesk Engine** | Open-source remote desktop core (P2P, encryption, relay) — used silently behind FreeDesk |
| **Request Flow** | Employee A sends connection request → Employee B accepts → session starts |
| **Auto-registration** | Device registers itself on first login — no admin input needed |

### User Types

| Type | `user.type` | Dashboard Access | Client App | How Created |
|------|-------------|------------------|------------|-------------|
| Super Admin | `dashboard` | Full access | Optional | `POST /api/auth/register` (web dashboard) |
| Dashboard Admin | `dashboard` | Managed permissions | Optional | Admin creates in Users page |
| Employee | `employee` | **No access** | Primary tool | Self-register from FreeDesk app (`POST /api/auth/register-employee`) |

---

## 2. System Architecture

```
┌─────────────────────────────────────────────────────────┐
│  USER LAPTOP (Windows)                                   │
│  ┌─────────────────────┐  ┌───────────────────────────┐ │
│  │  FreeDesk Client    │  │  RustDesk Engine (hidden)  │ │
│  │  (Flutter Desktop)  │──│  hbbs/hbbr client logic    │ │
│  │  • Login            │  │  • P2P connection          │ │
│  │  • Device list      │  │  • Screen capture          │ │
│  │  • Send/Accept req  │  │  • Encryption (NaCl)       │ │
│  │  • Session control  │  │  • NAT traversal           │ │
│  └─────────┬───────────┘  └───────────────────────────┘ │
└────────────┼─────────────────────────────────────────────┘
             │ HTTP + WebSocket
             ▼
┌─────────────────────────────────────────────────────────┐
│  SERVER (Docker)                                         │
│  ┌──────────────────┐  ┌──────────────────────────────┐ │
│  │  NestJS Backend   │  │  RustDesk Servers            │ │
│  │  • Auth (JWT)     │  │  • hbbs (ID/Rendezvous)     │ │
│  │  • RBAC           │  │  • hbbr (Relay)             │ │
│  │  • Requests       │  │                              │ │
│  │  • Sessions       │  │                              │ │
│  │  • Devices        │  │                              │ │
│  │  • WebSocket      │  │                              │ │
│  └────────┬─────────┘  └──────────────────────────────┘ │
│           │                                               │
│  ┌────────┴─────────┐                                     │
│  │  PostgreSQL       │  • organizations, users, devices  │
│  │                   │  • roles, permissions, sessions   │
│  │                   │  • connection_requests, access    │
│  └──────────────────┘                                     │
└─────────────────────────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────────────┐
│  ADMIN BROWSER                                           │
│  ┌────────────────────────────────────────────────────┐ │
│  │  Web Dashboard (NestJS-served HTML/JS)              │ │
│  │  • Login/Register          • Users management      │ │
│  │  • Devices overview        • Access management     │ │
│  │  • Active sessions         • Session history       │ │
│  │  • Connection requests     • Roles & permissions   │ │
│  └────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────┘
```

---

## 3. Folder Structure

```
rustdesk-app/
├── docker-compose.yml            # PostgreSQL + hbbs + hbbr
├── server-data/                   # RustDesk server data
├── start-all.ps1                  # Launch everything (dev)
│
├── backend/                       # NestJS API server
│   ├── .env                       # DATABASE_URL, JWT_SECRET, PORT
│   ├── package.json
│   ├── tsconfig.json
│   ├── public/
│   │   └── index.html             # Admin web dashboard
│   └── src/
│       ├── main.ts                # Bootstrap, CORS, global prefix
│       ├── app.module.ts          # Root module (imports all modules)
│       ├── app.controller.ts
│       ├── entities/              # TypeORM entities
│       │   ├── organization.entity.ts
│       │   ├── user.entity.ts         # type: dashboard | employee
│       │   ├── device.entity.ts       # auto-registered devices
│       │   ├── role.entity.ts
│       │   ├── permission.entity.ts   # 16 granular permissions
│       │   ├── user-permission-override.entity.ts
│       │   ├── device-access.entity.ts
│       │   ├── connection-request.entity.ts
│       │   └── session.entity.ts
│       ├── auth/                  # JWT auth + permissions guard
│       │   ├── auth.module.ts
│       │   ├── auth.service.ts       # register, login, JWT
│       │   ├── auth.controller.ts
│       │   ├── auth.dto.ts
│       │   ├── jwt.strategy.ts
│       │   └── permissions.guard.ts   # @RequirePermission decorator
│       ├── rbac/                  # Role-based access control
│       │   ├── rbac.module.ts
│       │   ├── rbac.service.ts       # seed, CRUD, hasPermission
│       │   └── rbac.controller.ts
│       ├── users/                 # User management
│       │   ├── users.module.ts
│       │   ├── users.service.ts
│       │   └── users.controller.ts
│       ├── organizations/
│       │   ├── organizations.module.ts
│       │   ├── organizations.service.ts
│       │   └── organizations.controller.ts
│       ├── devices/               # Device registration + management
│       │   ├── devices.module.ts
│       │   ├── devices.service.ts     # Auto-register + CRUD
│       │   ├── devices.controller.ts
│       │   └── devices.dto.ts
│       ├── access/                # Device access grants
│       │   ├── access.module.ts
│       │   ├── access.service.ts
│       │   └── access.controller.ts
│       ├── requests/              # Connection request system
│       │   ├── requests.module.ts
│       │   ├── requests.service.ts    # send, respond, cancel
│       │   └── requests.controller.ts
│       ├── sessions/              # Session tracking
│       │   ├── sessions.module.ts
│       │   ├── sessions.service.ts
│       │   └── sessions.controller.ts
│       └── websocket/              # Real-time notifications
│           ├── ws.module.ts
│           └── ws.gateway.ts          # Socket.IO gateway
│
└── freedesk-client/               # FreeDesk Windows desktop app
    ├── pubspec.yaml               # Flutter project
    ├── analysis_options.yaml
    ├── package.ps1                # ONE-COMMAND build → dist zip
    ├── setup.bat                  # End-user installer
    ├── README.md
    ├── assets/
    │   └── logo.svg               # FreeDesk logo
    └── lib/
        ├── main.dart              # Entry point + Provider setup
        ├── config.dart            # Server IP + API URLs
        ├── models/
        │   ├── device.dart        # Device model
        │   └── request.dart       # ConnectionRequest model
        ├── services/
        │   ├── api_service.dart   # HTTP client
        │   ├── auth_service.dart  # Login + token storage
        │   ├── socket_service.dart # WebSocket events
        │   └── rustdesk_engine.dart # Download/configure/launch engine
        ├── screens/
        │   ├── login_screen.dart  # Branded FreeDesk login
        │   └── home_screen.dart   # Devices, requests, session overlay
        └── widgets/               # (reusable components)
```

---

## 4. Database Schema

### Entity Relationship

```
Organization (1) ──< (N) User
Organization (1) ──< (N) Device
Organization (1) ──< (N) Role

User (N) >── (1) Role
User (1) ──< (N) UserPermissionOverride
User (1) ──< (N) Device (owner)
User (1) ──< (N) DeviceAccess
User (1) ──< (N) ConnectionRequest (fromUser/toUser)
User (1) ──< (N) Session

Device (1) ──< (N) DeviceAccess
Device (1) ──< (N) ConnectionRequest
Device (1) ──< (N) Session

Role (N) >──< (N) Permission (via role_permissions join table)

ConnectionRequest (1) ── (0..1) Session (via requestId)
```

### Key Tables

| Table | Purpose |
|-------|---------|
| `organizations` | Tenant isolation |
| `users` | email, password (bcrypt), type (dashboard/employee), roleId |
| `devices` | rustdeskId, hostname, os, status, orgId, userId (owner) |
| `roles` | name, orgId, description |
| `role_permissions` | Many-to-many: roleId ↔ permissionKey |
| `permissions` | 16 granular permissions (key, name, category) |
| `user_permission_overrides` | Per-user grant/deny exceptions |
| `device_access` | userId ↔ deviceId + permission (view/connect) |
| `connection_requests` | fromUserId, toUserId, deviceId, status (pending/accepted/rejected/cancelled/expired), sessionId |
| `sessions` | userId, deviceId, requestId, status (active/ended), startedAt, endedAt, duration |

---

## 5. Permission System (RBAC)

### Permissions (16 total)

| Category | Key | Who Gets It |
|----------|-----|-------------|
| admin | `dashboard.access` | Super Admin, Admin, Technician |
| devices | `devices.view` | All roles |
| devices | `devices.create` | Super Admin, Admin, Technician |
| devices | `devices.delete` | Super Admin, Admin, Technician |
| devices | `devices.connect` | Super Admin, Admin |
| devices | `devices.status` | Super Admin, Admin, Technician |
| requests | `requests.send` | Employee |
| requests | `requests.respond` | Employee |
| sessions | `sessions.view` | Super Admin, Admin, Technician |
| sessions | `sessions.history` | Super Admin, Admin, Technician |
| users | `users.view` | Super Admin, Admin, Technician |
| users | `users.create` | Super Admin, Admin |
| users | `users.delete` | Super Admin, Admin |
| users | `users.manage_access` | Super Admin, Admin |
| admin | `roles.manage` | Super Admin only |
| admin | `organization.manage` | Super Admin, Admin |

### Permission Check Flow

1. `@RequirePermission('permission.key')` decorator on controller method
2. `PermissionsGuard` intercepts request
3. Checks `UserPermissionOverride` table first (per-user exceptions)
4. If override exists: `grant` → allowed, `deny` → blocked
5. Otherwise: checks if user's role includes the permission
6. Allows/denies the request

---

## 6. Connection Request Flow

### Sequence

```
INITIATOR (Employee A)                    TARGET (Employee B)
─────────────────────                    ─────────────────
1. Opens FreeDesk                        1. Opens FreeDesk
2. Logs in (JWT)                         2. Logs in (JWT)
3. Device auto-registers                 3. Device auto-registers
   POST /api/devices/register               POST /api/devices/register
4. GET /api/requests/accessible          4. WebSocket connects
   → shows Bob's devices                5. Listens for requests
5. Clicks "Send Request" on Bob's device
   POST /api/requests/send               ← WS: connection_request
                                         6. Incoming request appears
                                         7. Clicks "Accept"
                                         POST /api/requests/:id/accept
   ← WS: request_accepted                → Server creates Session
   (includes sessionId, rustdeskId)      → Links requestId to session
8. Engine launches:                     8. Engine already running
   rustdesk.exe --connect <peerId>       (rustdesk.exe --server)
9. P2P connection established
   ═══════════ REMOTE SESSION ══════════>
10. Clicks "End Session"                 
    POST /api/sessions/:id/end
    Kills RustDesk process             11. FreeDesk returns to home
```

### API Endpoints

| Method | Path | Auth | Purpose |
|--------|------|------|---------|
| POST | `/api/auth/register` | No | Admin registers company + super admin account (web dashboard) |
| POST | `/api/auth/register-employee` | No | Employee self-registers from FreeDesk app |
| POST | `/api/auth/login` | No | Login (dashboard + client app) |
| GET | `/api/users/me` | JWT | Current user info |
| POST | `/api/devices/register` | JWT | Auto-register device from client
| GET | `/api/requests/accessible` | JWT | List devices user can request |
| POST | `/api/requests/send` | JWT | Send a connection request |
| POST | `/api/requests/:id/accept` | JWT | Accept incoming request |
| POST | `/api/requests/:id/reject` | JWT | Reject incoming request |
| POST | `/api/requests/:id/cancel` | JWT | Cancel outgoing request |
| GET | `/api/requests/incoming` | JWT | Pending incoming requests |
| GET | `/api/requests/sent` | JWT | Outgoing requests history |
| POST | `/api/sessions/:id/end` | JWT | End an active session |

### WebSocket Events

| Event | Direction | Data |
|-------|-----------|------|
| `connection_request` | Server → Target | requestId, fromUserId, fromUserEmail, deviceId, deviceName |
| `request_accepted` | Server → Initiator | requestId, sessionId, deviceId, rustdeskId |
| `request_rejected` | Server → Initiator | requestId, rejectedBy |
| `request_cancelled` | Server → Target | requestId |

---

## 7. RustDesk Engine Integration

### How It Works

FreeDesk never exposes the RustDesk UI. The engine is managed silently:

1. **On first launch**: `RustDeskEngine` downloads `rustdesk-1.3.8-x86_64.exe` to `%APPDATA%\FreeDesk\engine\`
2. **Config file written**: `RustDesk2.toml` with your server key, pointing to your hbbs
3. **Server mode**: RustDesk is launched with `--server --config <path>` — runs in background with no UI
4. **Connection**: When a request is accepted, RustDesk is launched with `--connect <peerId> --config <path>` — goes directly to remote desktop view, no RustDesk home screen
5. **FreeDesk overlay**: While session is active, FreeDesk shows a branded "Connected" screen with End Session button
6. **End session**: Kills the RustDesk process, notifies server

### What the User Sees

```
User opens FreeDesk → FreeDesk login → Device list → Send request
→ [RustDesk engine runs hidden in background]
→ Accept → RustDesk remote window opens (remote desktop view only)
→ FreeDesk shows "Connected" overlay
→ Click End Session → returns to device list
```

---

## 8. Environment & Configuration

### Backend (.env)

```env
DATABASE_URL=postgresql://rustdesk:rustdesk123@localhost:5434/rustdesk_app
JWT_SECRET=dev-secret-change-in-production
PORT=3001
```

### Docker Compose Services

| Service | Port | Purpose |
|---------|------|---------|
| PostgreSQL | 5434 | Application database |
| hbbs | 21115-21116, 21118 | RustDesk ID/Rendezvous server |
| hbbr | 21117, 21119 | RustDesk Relay server |

### FreeDesk Client (config.dart)

```dart
static const String apiBase = 'http://YOUR_IP:3001/api';
static const String wsUrl = 'http://YOUR_IP:3001';
static const String idServer = 'YOUR_IP';
static const int idServerPort = 21116;
static const String serverKey = 'mNEBXua95gRjsKi5pUPIqTIGY7LJ0CyzhweKwlYn27E=';
```

---

## 9. How to Run Locally (Development)

```powershell
# 1. Start services
cd rustdesk-app
docker compose up -d

# 2. Start backend
cd backend
npm run dev

# 3. Start FreeDesk client
cd freedesk-client
flutter run -d windows
```

Dashboard: `http://localhost:3001`  
API base: `http://localhost:3001/api`

---

## 10. Build & Distribute (Production)

```powershell
cd "C:\Users\Hp zbook\Desktop\project\rustdesk-app\freedesk-client"

# For localhost:
.\package.ps1

# For real server:
.\package.ps1 -ServerIP "192.168.1.100"
```

**Output:** `dist\FreeDesk-Setup.zip`

### Prerequisites
- Flutter SDK 3.4+
- Visual Studio 2022 with "Desktop development with C++"
- Run `flutter doctor -v` to verify

---

## 11. Correct Onboarding Flow

### Step 1: Admin registers company
1. Open `http://localhost:3001`
2. Click **Register** → enter company name, admin email, password
3. Admin is now Super Admin with full dashboard access
4. Admin can create additional **Dashboard Users** (management staff) from Users page

### Step 2: Employees self-register from FreeDesk
1. Give `FreeDesk-Setup.zip` to each employee
2. Employee installs FreeDesk → opens it
3. Employee clicks **Register** tab
4. Fills: email, password, **company name** (provided by admin)
5. FreeDesk calls `POST /api/auth/register-employee`
6. User created with `type: 'employee'`, `role: 'Employee'`
7. Device auto-registers with `POST /api/devices/register`

### Step 3: Admin grants access permissions
1. Admin opens dashboard → **Access** page
2. Sees all self-registered employees and their devices
3. Grants Alice access to Bob's device, and vice versa

### Step 4: Employees connect
1. Alice opens FreeDesk → sees Bob's device in accessible list
2. Clicks Send Request → Bob receives real-time notification
3. Bob clicks Accept → remote session starts

## 12. Testing on 2 Windows Laptops

### Setup (server machine)
1. `docker compose up -d` then `cd backend && npm run dev`
2. Open `http://localhost:3001` → Register as Super Admin
3. Note the company name you registered

### Install FreeDesk on each laptop
1. Build: `cd freedesk-client && .\package.ps1`
2. Copy `dist\FreeDesk-Setup.zip` to each laptop
3. Extract → double-click `setup.bat`

### Register employees
1. **Laptop A**: Open FreeDesk → Register tab → email: alice@test.com / password / company name
2. **Laptop B**: Open FreeDesk → Register tab → email: bob@test.com / password / company name

### Grant access (in dashboard)
1. Go to **Access** page
2. Select Alice → Select Bob's device → Permission: Connect → Grant
3. Select Bob → Select Alice's device → Permission: Connect → Grant

### Test connection
1. Laptop A (Alice): sees Bob's device → click Send Request
2. Laptop B (Bob): incoming request → click Accept
3. Remote session starts → Alice controls Bob's desktop
4. Alice clicks End Session to disconnect

---

## 12. Known Limitations

- RustDesk engine must be downloaded on first run (~15MB)
- Connection quality depends on NAT type (direct P2P vs relay)
- Single hbbs/hbbr for MVP — not HA
- No file transfer UI in FreeDesk client yet
- No session recording
- Windows-only client (macOS/Linux Flutter builds possible but not tested)
- `device_access` uses userId not deviceId (admin grants per-user access to devices)

## 13. Suggested Next Steps

- **Client**: Implement file transfer, chat, session recording
- **Server**: Multi-region relay deployment, load balancing
- **Client**: macOS and Linux builds
- **Client**: Auto-update mechanism
- **Security**: Rate limiting, IP allowlisting, session timeouts
- **Compliance**: Audit log export (CSV/PDF)
- **Production**: Upgrade to RustDesk Pro for SSO, web console, custom client generator
- **Branding**: Replace FreeDesk name/logo with final client branding