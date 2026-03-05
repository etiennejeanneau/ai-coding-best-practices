# AI Agent Configuration Guide

This guide explains how to configure AI coding agents so they follow your team's standards automatically. The key insight is simple: **the agent instruction file IS the coding standard**. It lives in the repo, evolves through PRs, and every team member's AI agent reads the same rules.

---

## Why This Matters

AI coding agents (Copilot, Claude Code, Cursor, Windsurf) generate code based on context. Without explicit instructions, they guess at conventions -- and guess differently each time. A shared instruction file in the repository eliminates this inconsistency.

When you update the instruction file via a PR, the change is reviewed, versioned, and immediately effective for everyone on the team. There is no separate "style guide" document that drifts out of sync.

---

## Supported Instruction Files

Each AI agent reads from a specific file path. You can maintain one canonical file and symlink or copy to the others, or maintain separate files if agents need different instructions.

| Agent | File Path | Format |
|-------|-----------|--------|
| GitHub Copilot | `.github/copilot-instructions.md` | Markdown |
| Claude Code | `CLAUDE.md` | Markdown |
| Cursor | `.cursorrules` | Plain text / Markdown |
| Windsurf | `.windsurfrules` | Plain text / Markdown |

All of these files should be committed to the repository root (or the specified subdirectory) and tracked in version control.

---

## What to Include

The instruction file should cover everything an AI agent needs to produce code that passes review on the first try. Below are the key sections.

### Commit Message Format

Define the format explicitly. AI agents are good at following structured formats when told exactly what is expected.

```
Use conventional commits: <type>(<scope>): <description>

Valid types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert
Scope is optional but encouraged.
Description must be lowercase, imperative mood, no period at the end.

Examples:
  feat(auth): add JWT token refresh endpoint
  fix(api): handle null response from external service
  test(campaigns): add unit tests for status transitions
```

### Branch Naming Convention

```
Branch naming: <type>/<TICKET_ID>/<short-slug>

Examples:
  feat/PROJ-1234/add-user-registration
  fix/PROJ-5678/null-pointer-on-empty-list
  chore/PROJ-9012/upgrade-dependencies
```

### Protected Branches

```
NEVER commit directly to: main, develop, release/*
All changes go through pull requests.
```

### Testing Requirements

```
Testing rules:
- Every feature or fix must include unit tests.
- Mock all external services (HTTP APIs, databases, cloud SDKs).
- Do not write tests that depend on network access or cloud resources.
- Target >= 80% code coverage on new code.
- Use pytest with fixtures; do not use unittest.TestCase.
```

### Pull Request Rules

```
PR rules:
- No direct pushes to protected branches.
- Squash WIP commits before requesting review.
- PR title must follow conventional commit format.
- Update CHANGELOG.md if the change is user-facing.
- Keep PRs under 400 lines of meaningful changes (exclude generated files).
```

### Security Rules

```
Security:
- NEVER hardcode secrets, API keys, passwords, or tokens in source code.
- Use environment variables or a secrets vault for all sensitive values.
- Do not log sensitive data, even at debug level.
- Do not commit .env files. Ensure .env is in .gitignore.
```

### Code Style

```
Code style:
- Write self-documenting code. Use clear function and variable names.
- Minimize comments. Do not add comments that restate what the code does.
- Add comments only to explain WHY, not WHAT.
- Follow the existing patterns in the codebase.
- Use type hints for all function signatures (Python).
```

### Deployment and Environment Strategy

```
Environments: dev -> staging -> production
Infrastructure is managed with Terraform in the infra/ directory.
Application configuration is environment-specific via environment variables.
Do not assume any specific environment in application code.
```

---

## Template with Placeholders

Below is a complete template. Replace the placeholder values (marked with `{...}`) with your team's specifics.

```markdown
# AI Agent Instructions

## Project Context
This is a {LANGUAGE} project for {BRIEF_DESCRIPTION}.
Package manager: {PACKAGE_MANAGER}
Python version: {PYTHON_VERSION}
Terraform version: {TERRAFORM_VERSION}

## Commit Messages
Use conventional commits: <type>(<scope>): <description>
Valid types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert

## Branch Naming
Format: <type>/{TICKET_PATTERN}/<short-slug>
Example: feat/{EXAMPLE_TICKET_ID}/add-user-endpoint

## Protected Branches
NEVER commit directly to: {PROTECTED_BRANCHES}

## Testing
- All features and fixes must include unit tests.
- Mock external services (HTTP, databases, {CLOUD_PROVIDER} SDKs).
- Use pytest. Target >= {COVERAGE_TARGET}% coverage.
- Run: {TEST_COMMAND}

## Code Quality
- Lint: {LINT_COMMAND}
- Format: {FORMAT_COMMAND}
- Security scan: {SECURITY_SCAN_COMMAND}
- IaC lint: {IAC_LINT_COMMAND}

## Security
- No secrets in code. Use {SECRETS_MECHANISM} for sensitive values.
- Do not commit .env files.

## Pull Requests
- No direct pushes to protected branches.
- Squash WIP commits.
- Keep PRs under 400 lines of meaningful changes.
- Update CHANGELOG.md for user-facing changes.

## Architecture Notes
{BRIEF_ARCHITECTURE_DESCRIPTION}
```

---

## Maintaining the Instruction File

1. **Treat it like code.** Changes go through PRs and code review.
2. **Keep it concise.** AI agents have context limits. A focused 50-100 line file is better than a 500-line document.
3. **Be specific.** "Follow best practices" is useless. "Use `pytest` with `--cov-fail-under=80`" is actionable.
4. **Update it when standards change.** If you adopt a new tool or convention, update the instruction file in the same PR.
5. **Test it.** After updating, ask the AI agent to generate code and verify it follows the new rules.

---

## Multi-Agent Strategy

If your team uses multiple AI agents, you have two options:

**Option A: Single source of truth.** Maintain one file (e.g., `.github/copilot-instructions.md`) and create symlinks or copies for other agents. Use a CI step or pre-commit hook to keep them in sync.

**Option B: Separate files.** Maintain each file independently. This allows agent-specific instructions (e.g., Cursor-specific keybinding hints) but requires more maintenance.

Option A is recommended for most teams. The coding standards should be identical regardless of which agent is used.

---

## Reference Configuration

A complete working instruction file is available at:

```
examples/copilot-instructions.md
```

Copy this file into your repository and fill in the placeholders for your team's conventions.
