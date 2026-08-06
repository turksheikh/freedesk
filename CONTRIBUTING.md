# Contributing to FreeDesk

Thank you for your interest in contributing to FreeDesk.

## Getting Started

1. Fork the repository
2. Create a feature branch: `git checkout -b feat/my-feature`
3. Make your changes
4. Ensure the backend builds: `cd backend && npm run build`
5. Commit: `git commit -m "feat: add my feature"`
6. Push: `git push origin feat/my-feature`
7. Open a Pull Request

## Commit Convention

We follow [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` new feature
- `fix:` bug fix
- `docs:` documentation only
- `refactor:` code change that neither fixes a bug nor adds a feature
- `test:` adding tests
- `chore:` maintenance tasks

## Development Setup

See [README.md](README.md#getting-started) for full setup instructions.

## Pull Request Checklist

- [ ] Backend builds without errors
- [ ] Flutter client builds without errors
- [ ] No hardcoded credentials or secrets
- [ ] Proper error handling added
- [ ] New endpoints have appropriate RBAC guards
- [ ] Documentation updated if needed

## Code Style

- Backend: Follow NestJS conventions
- Flutter: Follow Dart style guide
- Use 2-space indentation
- Use meaningful variable names
- Keep functions small and focused