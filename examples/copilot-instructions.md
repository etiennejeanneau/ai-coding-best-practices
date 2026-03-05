# AI Agent Coding Instructions

Follow these coding standards and practices for this repository.

## Commit Messages
- ALWAYS use Conventional Commits v1.0.0 format: `<type>(<optional scope>): short description`
- Valid types: `feat`, `fix`, `hotfix`, `docs`, `style`, `refactor`, `test`, `chore`
- Examples:
  - `feat(ui): add user login button`
  - `fix(auth): correct JWT expiration issue`

## Branch Naming
- NEVER commit directly to `develop`, `staging`, or `main`
- Branch formats:
  - Features: `feat/<TICKET_ID>/<slug>` (e.g., `feat/PROJ-123/enable-logging`)
  - Hotfixes: `hotfix/<TICKET_ID>/<slug>` (e.g., `hotfix/PROJ-456/production-issue`)
  - Chores: `chore/<slug>` (e.g., `chore/migrate-to-ruff-linter`)
  - Fixes: `fix/<slug>` (e.g., `fix/restore-terraform-backend`)
  - Docs: `docs/<slug>`
  - Refactors: `refactor/<slug>`
- Use kebab-case for slugs

## Code Quality Standards

### Unit Testing Requirements
- REQUIRED: Write unit tests for every new feature or logic path
- REQUIRED: Achieve unit test coverage on all new code lines
- Mock all external service calls (cloud APIs, databases, etc.)
- Use pytest with pytest-mock for mocking

### Testing Pattern
```python
from unittest import mock
import pytest

@mock.patch("mymodule.external_client")
def test_external_service(mock_client):
    mock_client.return_value.some_method.return_value = {"key": "value"}
    # Test logic here
```

## Pull Request Requirements
- NO direct pushes to protected branches - always use pull requests
- PRs must contain only relevant commits (squash WIP/debug/test commits)
- ALWAYS update CHANGELOG.md with new features or fixes
- Ensure pre-commit hooks pass

## Deployment and Environment
- Three-tier strategy: `develop` (dev) -> `staging` (staging) -> `main` (production)
- Non-production: rebase from develop or tag release candidates (`v1.2.0-rc1`)
- Production: merge staging to main, tag release (`v1.2.0`)

## Hotfix Process
- Create hotfix branches from `main`: `hotfix/<TICKET_ID>/description`
- Tag with release candidate for staging validation
- Update CHANGELOG.md
- Use merge (not squash) to maintain clean history
- ALWAYS rebase changes back to `develop` after merging to main

## Git Workflow Rules
- Use `git rebase` between main and develop - AVOID `git merge`
- Use `git push --force-with-lease` after rebasing
- Keep commit history clean and linear

## Code Comments
- Only comment code that needs clarification
- Prefer self-documenting code with clear variable/function names

## Security
- Ensure no secrets are committed to source code
- Use environment variables or a secrets manager (e.g., Vault, cloud-native KMS) for sensitive data
- Code will be scanned for security issues - address all findings
