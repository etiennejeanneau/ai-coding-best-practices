# 04 - Release Management

## Semantic Versioning

All releases follow [SemVer 2.0.0](https://semver.org/):

```
vMAJOR.MINOR.PATCH
```

| Component | Increment When |
|-----------|---------------|
| MAJOR | Breaking changes to public API or behavior |
| MINOR | New features, backward-compatible |
| PATCH | Bug fixes, backward-compatible |

### Pre-release Tags

| Tag Format | Environment | Purpose |
|------------|-------------|---------|
| `v1.2.3-beta.1` | staging | Early validation; may be unstable |
| `v1.2.3-rc1` | staging | Release candidate; feature-complete, final validation |
| `v1.2.3` | prod | Production release |

### Tag-to-Environment Mapping

| Tag Pattern | Deploys To | Example |
|-------------|-----------|---------|
| `v*.*.*-beta.*` | staging | `v1.2.0-beta.1` |
| `v*.*.*-rc*` | staging | `v1.2.0-rc1`, `v1.2.0-rc2` |
| `v*.*.*` (no suffix) | prod | `v1.2.0` |

Tags are created on the appropriate branch:

- **Beta and RC tags** are created on `nonprod`/`staging` or `main` before the final release.
- **Production tags** are created on `main` after the PR is merged.

---

## CHANGELOG

Maintain a `CHANGELOG.md` in the repository root using the [Keep a Changelog](https://keepachangelog.com/) format.

### Format

```markdown
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- New feature description

### Changed
- Modified behavior description

### Deprecated
- Feature that will be removed in a future version

### Removed
- Feature that was removed

### Fixed
- Bug fix description

### Security
- Vulnerability fix description

## [1.1.0] - 2026-02-15

### Added
- User authentication via JWT tokens
- Rate limiting on public API endpoints

### Fixed
- Null pointer exception in user profile endpoint

## [1.0.0] - 2026-01-10

### Added
- Initial release with core API functionality
```

### Section Definitions

| Section | What Goes Here |
|---------|---------------|
| **Added** | New features, new endpoints, new capabilities |
| **Changed** | Changes to existing functionality |
| **Deprecated** | Features marked for future removal |
| **Removed** | Features removed in this release |
| **Fixed** | Bug fixes |
| **Security** | Vulnerability patches, dependency updates for CVEs |

### Rules

- Every PR that changes user-facing behavior must update the `[Unreleased]` section.
- When cutting a release, move `[Unreleased]` entries under the new version header with the release date.
- The CI quality gate checks that `CHANGELOG.md` was modified in the PR. See [02 - CI/CD Pipelines](02-ci-cd-pipelines.md).

---

## Hotfix Process

Hotfixes are urgent production fixes that bypass the normal `develop` -> `nonprod` -> `main` flow.

### Steps

```
1. Branch from main
   git checkout main
   git pull
   git checkout -b hotfix/TICKET-789/fix-billing-crash

2. Implement the fix
   (make changes, commit with conventional format)
   git commit -m "hotfix(billing): fix crash on null tax rate"

3. Push and create PR to main
   git push -u origin hotfix/TICKET-789/fix-billing-crash

4. Tag a release candidate for staging validation
   git tag v1.2.1-rc1
   git push origin v1.2.1-rc1

5. Validate in staging
   (run smoke tests, verify the fix)

6. Merge PR to main
   (after required approvals)

7. Tag production release
   git checkout main
   git pull
   git tag v1.2.1
   git push origin v1.2.1

8. Rebase back to develop
   git checkout develop
   git rebase main
   git push --force-with-lease
```

### Diagram

```
     main ----*----------*-----> v1.2.1
              |          ^
              |          | merge
              v          |
     hotfix/TICKET-789 --+
              |
              | v1.2.1-rc1 (staging validation)
              v
           staging

     develop <--- rebase from main (step 8)
```

---

## Release Checklist

### Before Production Release

- [ ] All items in `[Unreleased]` section of CHANGELOG are accurate
- [ ] Version number in `pyproject.toml` (or equivalent) is updated
- [ ] Release candidate tag was deployed and validated in staging
- [ ] All CI checks pass on `main`
- [ ] Required approvals obtained on the PR
- [ ] No open security advisories on dependencies
- [ ] Breaking changes (if any) are documented and communicated

### After Production Release

- [ ] Production tag (`vX.Y.Z`) is created on `main`
- [ ] Deployment to production is confirmed successful
- [ ] Smoke tests pass in production
- [ ] `CHANGELOG.md` `[Unreleased]` entries moved under new version header
- [ ] Release notes published (GitHub Release, wiki, or equivalent)
- [ ] `develop` branch rebased onto `main` to incorporate the release
- [ ] Stakeholders notified of the release

---

## Rollback Options

When a production release introduces a problem, choose the appropriate rollback strategy:

### Option 1: Revert Commit + New Tag

Best for: Code-level issues where the previous behavior was correct.

```bash
git checkout main
git revert <bad-commit-sha>
git commit -m "fix: revert broken feature X"
git tag v1.2.2
git push origin main v1.2.2
```

This creates a forward-moving history. The revert is itself a commit that can be reviewed and understood.

### Option 2: Redeploy Previous Tag

Best for: Immediate rollback needed while investigating the root cause.

```bash
# Trigger deployment of the previous known-good tag
# This is CI-platform specific:
# - Re-run the deploy workflow for tag v1.2.0
# - Or use a manual workflow dispatch with the tag as input
```

This does not change git history. The broken tag still exists, but production runs the previous version.

### Option 3: Manual Workflow Dispatch

Best for: Teams that want explicit control over rollback deployments.

```yaml
name: Rollback

on:
  workflow_dispatch:
    inputs:
      tag:
        description: "Tag to deploy (e.g., v1.2.0)"
        required: true
      environment:
        description: "Target environment"
        required: true
        type: choice
        options:
          - staging
          - prod

jobs:
  rollback:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          ref: ${{ inputs.tag }}

      - name: Deploy ${{ inputs.tag }} to ${{ inputs.environment }}
        run: |
          echo "Rolling back to ${{ inputs.tag }} in ${{ inputs.environment }}"
          # Add deployment commands here
```

### Choosing a Rollback Strategy

| Scenario | Recommended Option |
|----------|-------------------|
| Bug found within minutes of deploy | Option 2 (redeploy previous tag) |
| Bug found hours/days later | Option 1 (revert commit + new tag) |
| Need to deploy arbitrary past version | Option 3 (manual workflow dispatch) |
| Infrastructure change caused the issue | Revert Terraform and run a new plan/apply cycle |

---

## Reference Files

See [`examples/CHANGELOG-template.md`](examples/CHANGELOG-template.md) for a ready-to-use changelog template.
