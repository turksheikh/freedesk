<p align="center">
  <h1 align="center">FreeDesk</h1>
  <p align="center">Enterprise Remote Desktop Platform</p>
</p>

FreeDesk is an enterprise remote desktop platform that lets organizations give employees secure remote access to their office computers. It uses **RustDesk's open-source engine** under the hood (P2P encryption, NAT traversal, relay) but wraps it in a **fully branded experience** — employees never see RustDesk.

## Features

- **Two-tier user model**: Dashboard users (management) vs Employees (end users)
- **Employee self-registration with admin approval**: Employees install FreeDesk → register → admin approves → device auto-registers
- **Request → Accept flow**: Employee A sends connection request → Employee B accepts → session starts
- **Advanced RBAC**: 16 granular permissions across devices, sessions, users, and admin panels
- **Real-time WebSocket notifications**: Instant request delivery, accept/reject/cancel events
- **Auto device registration**: No manual peer ID entry needed
- **Admin dashboard**: User management, access control, session monitoring, audit history
- **Deactivation support**: Soft-deactivate employees, reuse hardware for new hires
- **Windows desktop client**: Native Flutter app with branded login, device list, request management
- **Self-hosted**: Full control over your infrastructure (hbbs + hbbr servers)

## Architecture

```
┌─────────────────┐     ┌─────────────────────┐     ┌─────────────────┐
│  Admin Browser   │────▶│  NestJS Backend      │◀────│  FreeDesk Client │
│  (Web Dashboard) │     │  (API + WebSocket)   │     │  (Flutter Win)   │
└─────────────────┘     └──────────┬──────────┘     └────────┬────────┘
                                   │                         │
                          ┌────────┴────────┐         ┌──────┴──────┐
                          │   PostgreSQL    │         │  RustDesk   │
                          │   (App DB)      │         │  Engine     │
                          └─────────────────┘         │  (hidden)   │
                                                       └─────────────┘
                                   │
                          ┌────────┴────────┐
                          │  hbbs + hbbr    │
                          │  (Docker)       │
                          └─────────────────┘
```

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Backend API | NestJS (TypeScript) |
| Database | PostgreSQL |
| ORM | TypeORM |
| Auth | JWT + Passport |
| Real-time | Socket.IO |
| Admin Dashboard | Vanilla HTML/CSS/JS (served by NestJS) |
| Desktop Client | Flutter (Windows) |
| Remote Engine | RustDesk (Rust, NaCl encryption) |
| Infrastructure | Docker Compose |

## Getting Started

### Prerequisites

- Docker Desktop
- Node.js 18+
- Flutter SDK 3.4+ (for Windows client)
- Visual Studio 2022 with "Desktop development with C++" (for Flutter Windows build)

### 1. Start the backend

```powershell
cd rustdesk-app
cp backend/.env.example backend/.env
docker compose up -d
cd backend
npm install
npm run dev
```

Dashboard: http://localhost:3001

### 2. Start the FreeDesk client (development)

```powershell
cd freedesk-client
flutter pub get
flutter run -d windows
```

### 3. Build the Windows installer package

```powershell
cd freedesk-client
.\package.ps1
# Output: dist\FreeDesk-Setup.zip
```

For production server:
```powershell
.\package.ps1 -ServerIP "192.168.1.100"
```

## Environment Variables

Copy `backend/.env.example` to `backend/.env`:

| Variable | Default | Description |
|----------|---------|-------------|
| `DATABASE_URL` | `postgresql://...` | PostgreSQL connection string |
| `JWT_SECRET` | (required) | Secret key for JWT signing |
| `PORT` | `3001` | Backend server port |

## Project Structure

```
rustdesk-app/
├── docker-compose.yml          # PostgreSQL + hbbs + hbbr
├── ARCHITECTURE.md             # Full architecture documentation
├── start-all.ps1               # Dev environment launcher
├── backend/                    # NestJS API server
│   ├── src/
│   │   ├── entities/           # TypeORM entities
│   │   ├── auth/               # JWT auth + permissions
│   │   ├── rbac/               # Role-based access control
│   │   ├── users/              # User management
│   │   ├── devices/            # Device registration
│   │   ├── access/             # Device access grants
│   │   ├── requests/           # Connection request system
│   │   ├── sessions/           # Session tracking
│   │   └── websocket/          # Real-time notifications
│   └── public/
│       └── index.html          # Admin web dashboard
└── freedesk-client/            # Windows desktop app
    ├── lib/
    │   ├── main.dart
    │   ├── config.dart
    │   ├── models/
    │   ├── services/           # Auth, API, WebSocket, RustDesk engine
    │   └── screens/            # Login, Home, Session
    ├── package.ps1              # One-command build + package
    └── setup.bat                # End-user installer
```

## Connection Flow

1. Employee installs FreeDesk → registers with company name
2. Admin approves registration in dashboard
3. Employee logs in → device auto-registers
4. Admin grants request permissions (User A → User B's device)
5. User A sends connection request from FreeDesk
6. User B receives real-time notification → accepts
7. Remote session starts via RustDesk engine (P2P)
8. Session ends cleanly with audit log

## Screenshots

> Add screenshots after initial setup:
> - Admin Dashboard: Users list with pending approvals
> - Admin Dashboard: Active sessions monitor
> - FreeDesk Login: Branded sign-in screen
> - FreeDesk Home: Device list + incoming requests
> - FreeDesk Session: Active remote session overlay

## Roadmap

- [x] Employee self-registration + admin approval
- [x] Request → Accept/Reject flow
- [x] Advanced RBAC (16 permissions)
- [x] WebSocket real-time notifications
- [x] Flutter Windows client
- [x] Device deactivation + reuse
- [ ] macOS / Linux client builds
- [ ] File transfer UI
- [ ] Session recording
- [ ] Multi-region relay deployment
- [ ] SSO / OIDC integration
- [ ] CI/CD pipeline
- [ ] Auto-update mechanism

## License

MIT — see [LICENSE](LICENSE)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md)

## Security

See [SECURITY.md](SECURITY.md)