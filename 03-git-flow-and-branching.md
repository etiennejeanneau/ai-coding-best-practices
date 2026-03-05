# 03 - Git Flow and Branching

## Branching Strategy

### Three-Tier Flow

```
feature/TICKET-123/add-user-api
        |
        v
    develop          (integration branch -- CI runs, dev environment deploys)
        |
        v
  nonprod/staging    (pre-production validation -- staging environment deploys)
        |
        v
      main           (production -- tagged releases deploy to prod)
```

**When three tiers are needed:** Projects with separate dev and staging environments, multiple teams integrating in parallel, or regulatory requirements for pre-production validation.

**When two tiers suffice:** Small teams, single integration environment, or projects where `develop` maps directly to a staging environment. In this case, drop the `nonprod/staging` branch and promote directly from `develop` to `main`.

### ASCII Flow Diagram

```
  feature/TICKET-123/slug
       |
       | PR (squash merge)
       v
   develop ---------> deploy to dev
       |
       | PR (rebase merge)
       v
   nonprod ---------> deploy to staging
       |
       | PR (rebase merge)      v*.*.* tag
       v                           |
     main -----------> deploy to prod
       ^
       |
  hotfix/TICKET-456/slug
```

---

## Branch Naming Convention

### Format

```
<type>/<ticket>/<slug>       # for feat and hotfix
<type>/<slug>                # for chore, fix, docs, refactor
```

### Types

| Type | Requires Ticket | Purpose |
|------|----------------|---------|
| `feat` | Yes | New feature or enhancement |
| `hotfix` | Yes | Urgent fix branched from `main` |
| `chore` | No | Maintenance, dependency updates |
| `fix` | No | Bug fix (non-urgent) |
| `docs` | No | Documentation only |
| `refactor` | No | Code restructuring without behavior change |

### Ticket Pattern

The ticket pattern is project-specific. Configure it to match your issue tracker:

| Tracker | Pattern | Example Branch |
|---------|---------|----------------|
| Jira | `[A-Z]+-[0-9]+` | `feat/PROJ-123/add-user-api` |
| ServiceNow | `STRY[0-9]+` | `feat/STRY0562710/add-user-api` |
| GitHub Issues | `[0-9]+` | `feat/42/add-user-api` |
| Linear | `[A-Z]+-[0-9]+` | `feat/ENG-456/add-user-api` |

### CI Regex

Adapt the `TICKET_PATTERN` placeholder to your tracker:

```bash
TICKET_PATTERN="TICKET-[0-9]+"  # Replace with your pattern
REGEX="^((feat|hotfix)/${TICKET_PATTERN}/[a-z0-9-]+|(chore|fix|docs|refactor)/[a-z0-9-]+)$"
```

---

## Conventional Commits

### Format

```
<type>(<scope>): <description>

[optional body]

[optional footer(s)]
```

### Types

| Type | Description |
|------|-------------|
| `feat` | A new feature |
| `fix` | A bug fix |
| `hotfix` | An urgent production fix |
| `docs` | Documentation changes only |
| `style` | Formatting, whitespace, semicolons (no logic change) |
| `refactor` | Code change that neither fixes a bug nor adds a feature |
| `test` | Adding or updating tests |
| `chore` | Build, CI, dependency updates, tooling |

### Examples

```
feat(auth): add JWT token refresh endpoint
fix(api): handle null response from upstream service
docs(readme): update deployment instructions
chore(deps): bump ruff from 0.5.0 to 0.6.1
hotfix(billing): correct tax calculation for EU regions
refactor(models): extract base class for repository pattern
test(auth): add integration tests for token expiry
```

### Enforcement

Conventional commits are enforced at two levels:

1. **Pre-commit hook** (local): Commitizen validates the commit message format at the `commit-msg` stage. See [01 - Pre-commit Hooks](01-pre-commit-hooks.md).
2. **CI quality gate** (remote): The quality gate workflow validates all commit messages in the PR. See [02 - CI/CD Pipelines](02-ci-cd-pipelines.md).

---

## Merge and Rebase Strategy

### Feature to Develop

Use **squash merge** for feature branches into `develop`. This collapses work-in-progress commits into a single, clean commit with a conventional message.

### Between Protected Branches

Use **rebase** when promoting changes between protected branches (`develop` -> `nonprod` -> `main`). This maintains a linear history.

```bash
# Promoting develop to nonprod
git checkout nonprod
git rebase develop
git push --force-with-lease
```

Always use `--force-with-lease` instead of `--force`. It prevents overwriting commits pushed by others since your last fetch.

### Keeping Feature Branches Updated

Rebase feature branches onto `develop` to stay current:

```bash
git checkout feat/TICKET-123/add-user-api
git rebase develop
git push --force-with-lease
```

---

## PR Discipline

### Rules

- **No direct pushes** to protected branches (`develop`, `nonprod`/`staging`, `main`).
- **Squash WIP commits** before requesting review, or use squash merge.
- **Update CHANGELOG.md** in every PR that changes user-facing behavior. The quality gate enforces this.
- **Keep PRs small.** If a PR is too large to review in 15 minutes, the story needs further decomposition. See [08 - Story Decomposition](08-story-decomposition.md).
- **One concern per PR.** Do not mix feature work with refactoring or dependency updates.

### PR Title

The PR title should follow conventional commit format, as it becomes the squash merge commit message:

```
feat(auth): add JWT token refresh endpoint (#42)
```

---

## Branch Protection Rules

| Branch | Required Approvals | Force Push | Delete Branch | Status Checks Required |
|--------|--------------------|------------|---------------|----------------------|
| `main` | 2 | No | No | Code Quality, Quality Gate |
| `nonprod` / `staging` | 1 | Yes (for rebase) | No | Code Quality |
| `develop` | 1 | No | No | Code Quality, Quality Gate |

### Configuration Notes

- **main requires 2 approvals** because production changes carry the highest risk.
- **nonprod allows force push** to enable rebase promotion from `develop`. Only maintainers should have this permission.
- **develop requires quality gate** because it is the primary integration point where branch naming and commit message standards are enforced.

---

## Reference Files

See [`examples/.commitlintrc.json`](examples/.commitlintrc.json) for a commitlint configuration that enforces the conventions described in this document.

If using Commitizen instead of commitlint, configure it in `pyproject.toml`:

```toml
[tool.commitizen]
name = "cz_conventional_commits"
version = "0.1.0"
tag_format = "v$version"
allowed_prefixes = ["Merge", "Revert"]
```
