# 01 - Pre-commit Hooks

## Why Pre-commit Hooks Matter More with AI Agents

AI agents generate large volumes of code quickly. A single prompting session can produce hundreds of lines across multiple files. Without local quality gates, these large diffs flow directly into PRs, where every formatting issue, linting violation, and security problem becomes a reviewer's burden.

Pre-commit hooks act as an automated first pass. They catch problems **at commit time**, before code enters the repository history. This is especially important with AI-generated code because:

- **Large diffs are hard to review manually.** Automated checks reduce the surface area reviewers need to inspect.
- **AI agents make consistent categories of mistakes.** Trailing whitespace, inconsistent formatting, overly long lines, missing newlines at end of file -- these are trivially caught by hooks.
- **Fast generation encourages fast commits.** Developers working with AI tend to commit more frequently. Hooks ensure each commit meets a baseline quality bar.

---

## Recommended Hooks

### General

These hooks apply to all file types and catch common issues.

| Hook | Purpose |
|------|---------|
| `trailing-whitespace` | Remove trailing whitespace from all files |
| `end-of-file-fixer` | Ensure files end with a newline |
| `check-yaml` (with `--unsafe`) | Validate YAML syntax; `--unsafe` allows custom tags |
| `check-json` | Validate JSON syntax |
| `check-added-large-files` (with `--maxkb=1000`) | Prevent accidentally committing large files |
| `check-merge-conflict` | Detect unresolved merge conflict markers |
| `detect-private-key` | Catch private keys before they enter the repo |
| `mixed-line-ending` | Enforce consistent line endings (LF) |

Source: the standard `pre-commit-hooks` repository.

### Python: Ruff

Ruff replaces Black, isort, flake8, and several other tools with a single, fast binary.

| Hook | Purpose |
|------|---------|
| `ruff check --fix` | Lint Python code and auto-fix safe violations |
| `ruff format` | Format Python code (Black-compatible) |

See [05 - Python Tooling](05-python-tooling.md) for Ruff configuration details.

### Python: Cognitive Complexity

| Hook | Purpose |
|------|---------|
| `complexipy` | Flag functions with high cognitive complexity (default threshold: 15) |

[complexipy](https://github.com/rohaquinlop/complexipy) measures cognitive complexity -- how hard code is for a human to understand. This is especially useful with AI-generated code, which tends to produce deeply nested, hard-to-review functions. See [05 - Python Tooling](05-python-tooling.md) for details on cognitive vs. cyclomatic complexity.

### Terraform

| Hook | Purpose |
|------|---------|
| `terraform fmt` | Standardize HCL formatting |
| `terraform validate` | Check configuration validity |
| `tflint` | Lint Terraform for best practices and provider-specific rules |

> **Cross-platform note:** Terraform pre-commit hooks typically rely on Docker or native binaries. On Windows, these hooks may not work without WSL or Docker Desktop. **Comment them out locally on Windows machines and enforce them in CI instead.** See [02 - CI/CD Pipelines](02-ci-cd-pipelines.md) for CI-based Terraform validation.

### Commits: Conventional Commit Validation

| Hook | Stage | Purpose |
|------|-------|---------|
| `commitizen` | `commit-msg` | Validate that commit messages follow the conventional commits format |

This runs on the `commit-msg` stage (not `pre-commit`), inspecting the commit message after it is written. See [03 - Git Flow and Branching](03-git-flow-and-branching.md) for the conventional commits specification.

### Secrets Detection

| Hook | Purpose |
|------|---------|
| `detect-secrets` | Scan for secrets using a baseline file |

Initialize the baseline with:

```bash
detect-secrets scan > .secrets.baseline
```

Review and audit the baseline periodically:

```bash
detect-secrets audit .secrets.baseline
```

---

## Sample Configuration

A complete `.pre-commit-config.yaml` is available at [`examples/.pre-commit-config.yaml`](examples/.pre-commit-config.yaml).

The structure follows this pattern:

```yaml
repos:
  # General hooks
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.x.x
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
      - id: check-yaml
        args: ["--unsafe"]
      - id: check-json
      - id: check-added-large-files
        args: ["--maxkb=1000"]
      - id: check-merge-conflict
      - id: detect-private-key
      - id: mixed-line-ending

  # Python - Ruff
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.x.x
    hooks:
      - id: ruff
        args: ["check", "--fix"]
      - id: ruff-format

  # Cognitive complexity
  - repo: https://github.com/rohaquinlop/complexipy-pre-commit
    rev: v4.x.x
    hooks:
      - id: complexipy

  # Terraform (comment out on Windows, enforce in CI)
  # - repo: https://github.com/antonbabenko/pre-commit-terraform
  #   rev: v1.x.x
  #   hooks:
  #     - id: terraform_fmt
  #     - id: terraform_validate
  #     - id: terraform_tflint

  # Conventional commits
  - repo: https://github.com/commitizen-tools/commitizen
    rev: v3.x.x
    hooks:
      - id: commitizen
        stages: [commit-msg]

  # Secrets
  - repo: https://github.com/Yelp/detect-secrets
    rev: v1.x.x
    hooks:
      - id: detect-secrets
        args: ["--baseline", ".secrets.baseline"]
```

---

## Installation

```bash
# Install pre-commit
pip install pre-commit

# Install hooks in the repository
pre-commit install
pre-commit install --hook-type commit-msg

# Run against all files (first time or after config changes)
pre-commit run --all-files
```

---

## Alternatives Comparison

| Category | Recommended | Alternative | Notes |
|----------|------------|-------------|-------|
| Python linting + formatting | **Ruff** | Black + isort + flake8 | Ruff is 10-100x faster and replaces all three |
| Secrets detection | **detect-secrets** | gitleaks | detect-secrets uses a baseline approach; gitleaks scans git history |
| Commit validation | **Commitizen** | commitlint | Commitizen is Python-native; commitlint requires Node.js |

Choose based on your team's ecosystem. If you are already running Node.js tooling, commitlint is a valid choice. For Python-only projects, Commitizen avoids adding a Node.js dependency.

---

## Troubleshooting

**Hooks are slow on first run:** Pre-commit downloads and builds hook environments on first use. Subsequent runs use cached environments.

**Terraform hooks fail on Windows:** This is expected. Comment out Terraform hooks locally and rely on CI. See the cross-platform note above.

**detect-secrets flags false positives:** Update the baseline file. Run `detect-secrets audit .secrets.baseline` to mark known false positives.

**Ruff conflicts with existing Black/isort config:** Remove `.black.toml`, `pyproject.toml` Black/isort sections, and `.flake8` when migrating to Ruff. Ruff reads its configuration from `pyproject.toml` under `[tool.ruff]`.
