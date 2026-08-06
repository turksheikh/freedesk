# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in FreeDesk, please **do not** open a public issue.

Send a detailed report to the project maintainers with:

- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

We will respond within 48 hours and work with you to address the issue.

## Supported Versions

| Version | Supported |
|---------|-----------|
| 1.x.x   | ✅        |

## Security Best Practices

When deploying FreeDesk in production:

1. **Change all default credentials** — JWT secrets, database passwords
2. **Enable HTTPS** — Deploy behind a reverse proxy with TLS
3. **Restrict ports** — Only expose necessary ports through firewall
4. **Rotate keys** — Regenerate RustDesk server keys periodically
5. **Audit logs** — Monitor session history for unauthorized access
6. **Rate limiting** — Add a reverse proxy with rate limiting for production

## Known Security Architecture

- JWT-based authentication with Passport.js
- Role-based access control with 16 granular permissions
- Per-user permission overrides for exceptions
- Password hashing via bcrypt
- End-to-end NaCl encryption for remote sessions (via RustDesk engine)
- Device ownership verification via orgId scoping