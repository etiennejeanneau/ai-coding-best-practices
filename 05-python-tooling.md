# Python Tooling Guide

This guide covers the recommended Python tooling stack for projects using AI-assisted development. The goal is a minimal, fast, and consistent setup that works across local development and CI pipelines.

---

## Ruff: One Tool to Replace Them All

[Ruff](https://docs.astral.sh/ruff/) replaces flake8, isort, Black, and pyupgrade in a single binary. It is written in Rust, runs 10-100x faster than the tools it replaces, and consolidates configuration into one place.

### Configuration in `pyproject.toml`

```toml
[tool.ruff]
target-version = "py311"
line-length = 120

[tool.ruff.lint]
select = [
    "E",   # pycodestyle errors
    "W",   # pycodestyle warnings
    "F",   # pyflakes
    "I",   # isort
    "N",   # pep8-naming
    "UP",  # pyupgrade
    "B",   # flake8-bugbear
    "C4",  # flake8-comprehensions
]

[tool.ruff.lint.isort]
known-first-party = ["your_package_name"]

[tool.ruff.format]
quote-style = "double"
indent-style = "space"
```

### Rule Selection Rationale

| Rule Set | Code | Purpose |
|----------|------|---------|
| pycodestyle errors | `E` | Core PEP 8 error detection |
| pycodestyle warnings | `W` | Whitespace and minor style warnings |
| pyflakes | `F` | Unused imports, undefined names, logical errors |
| isort | `I` | Consistent import ordering and grouping |
| pep8-naming | `N` | Naming conventions (classes, functions, variables) |
| pyupgrade | `UP` | Modernize syntax to target Python version |
| flake8-bugbear | `B` | Common bug patterns and design problems |
| flake8-comprehensions | `C4` | Simplify unnecessary list/dict/set comprehensions |

### Running Ruff

```bash
# Lint (check mode)
ruff check .

# Lint (fix mode)
ruff check --fix .

# Format (check mode)
ruff format --check .

# Format (apply)
ruff format .
```

In CI, use check mode so the pipeline fails on violations rather than silently fixing them:

```bash
ruff check .
ruff format --check .
```

---

## Bandit: Security Static Analysis

[Bandit](https://bandit.readthedocs.io/) scans Python code for common security issues such as hardcoded passwords, use of insecure functions, and SQL injection patterns.

### Configuration in `pyproject.toml`

```toml
[tool.bandit]
exclude_dirs = ["tests", ".venv", "venv", "__pycache__", "scripts"]
skips = ["B101"]
```

- **B101 (`assert_used`)** is skipped because `assert` is standard practice in test files. Since `tests/` is already excluded, this skip covers any assertions used in non-test utility code during development.

### Running Bandit

```bash
# Scan the project
bandit -r src/

# With pyproject.toml config (auto-detected)
bandit -c pyproject.toml -r .
```

---

## pytest: Testing Framework

[pytest](https://docs.pytest.org/) is the standard testing framework. Configure it in `pyproject.toml` alongside your other tools.

### Configuration in `pyproject.toml`

```toml
[tool.pytest.ini_options]
testpaths = ["tests"]
python_files = ["test_*.py"]
python_functions = ["test_*"]
strict-markers = true
addopts = [
    "--cov=src",
    "--cov-report=term-missing",
    "--cov-report=html:reports/coverage-html",
    "--cov-report=xml:reports/coverage.xml",
    "--cov-branch",
    "--cov-fail-under=80",
]
markers = [
    "unit: unit tests",
    "integration: integration tests (may require external services)",
]
```

### Key Options Explained

| Option | Purpose |
|--------|---------|
| `--cov=src` | Measure coverage for the `src/` directory |
| `--cov-report=term-missing` | Show uncovered lines in terminal output |
| `--cov-report=html` | Generate browsable HTML coverage report |
| `--cov-report=xml` | Generate XML report for CI artifact upload |
| `--cov-branch` | Measure branch coverage, not just line coverage |
| `--cov-fail-under=80` | Fail the test run if coverage drops below 80% |
| `--strict-markers` | Error on unregistered markers (catches typos) |

### Recommended Plugins

| Plugin | Purpose |
|--------|---------|
| `pytest-cov` | Coverage measurement and reporting |
| `pytest-mock` | Convenient `mocker` fixture wrapping `unittest.mock` |
| `pytest-asyncio` | Support for testing `async` functions |

Install them as development dependencies:

```bash
pip install pytest pytest-cov pytest-mock pytest-asyncio
```

---

## Cognitive Complexity: complexipy

[Cognitive complexity](https://www.sonarsource.com/docs/CognitiveComplexity.pdf) measures how difficult code is for a **human** to understand. Unlike cyclomatic complexity (which counts execution paths), cognitive complexity penalizes nesting depth, break-in-flow patterns, and recursion -- things that make code harder to read and review.

This matters even more with AI-generated code: AI agents tend to produce deeply nested logic, long functions, and complex conditionals that pass all tests but are difficult for humans to review and maintain.

### Why Not Ruff's C901?

Ruff includes the `C901` rule from mccabe, but that measures **cyclomatic** complexity (execution paths), not **cognitive** complexity (human comprehension). These are different metrics. [Cognitive complexity support in Ruff is an open feature request](https://github.com/astral-sh/ruff/issues/2418) but is not yet implemented.

### complexipy

[complexipy](https://github.com/rohaquinlop/complexipy) is a cognitive complexity analyzer for Python, written in Rust. It is actively maintained, fast, and integrates into multiple workflows.

**Install:**

```bash
pip install complexipy
```

**Run from the command line:**

```bash
# Analyze a directory
complexipy src/

# With a custom threshold (default is 15)
complexipy src/ --max-complexity-allowed 10
```

**Configuration in `pyproject.toml`:**

```toml
[tool.complexipy]
paths = ["src"]
max-complexity-allowed = 15
quiet = false
```

### Integration Options

| Integration | Setup |
|-------------|-------|
| **Pre-commit hook** | Add the `complexipy-pre-commit` repo to `.pre-commit-config.yaml` |
| **CI pipeline** | Run `complexipy src/ --max-complexity-allowed 15` as a step |
| **VS Code extension** | Install the complexipy extension from the marketplace |
| **GitHub Action** | Use the complexipy GitHub Action in your workflow |

**Pre-commit configuration:**

```yaml
- repo: https://github.com/rohaquinlop/complexipy-pre-commit
  rev: v4.2.0
  hooks:
    - id: complexipy
```

### Cognitive vs. Cyclomatic Complexity

| Aspect | Cyclomatic (C901/mccabe) | Cognitive (complexipy) |
|--------|--------------------------|----------------------|
| Measures | Number of execution paths | Human comprehension difficulty |
| Nesting penalty | None | Incremental penalty per nesting level |
| `break`/`continue` | Adds a path | Adds comprehension cost |
| Typical threshold | 10 | 15 |
| Tool | Ruff `C901` | complexipy |

You can use both: Ruff's `C901` catches functions with too many paths, and complexipy catches functions that are hard to read even if they have few paths.

### Alternatives

| Tool | Status | Notes |
|------|--------|-------|
| **complexipy** | Active, Rust-based | Recommended -- fast, pre-commit/CI/VS Code support |
| flake8-cognitive-complexity | Inactive (no releases since 2022) | Only useful if you still use flake8 |
| cognitive_complexity (library) | Inactive | Programmatic use only, powers the flake8 plugin |

---

## Coverage Without SonarQube

You do not need SonarQube or any external platform to enforce coverage standards. The built-in tools provide everything needed.

### CI Enforcement Strategy

1. **Threshold enforcement**: `--cov-fail-under=80` fails the pipeline if coverage drops. No external service required.

2. **Reports as CI artifacts**: Upload the HTML and XML reports as pipeline artifacts so developers can inspect coverage without running tests locally.

   ```yaml
   # Generic CI example
   steps:
     - name: Run tests
       run: pytest

     - name: Upload coverage report
       uses: actions/upload-artifact@v4
       with:
         name: coverage-report
         path: reports/
       if: always()
   ```

3. **Terminal output**: `--cov-report=term-missing` prints uncovered lines directly in the CI log, making it easy to spot gaps without downloading artifacts.

### Report Formats

| Format | Flag | Use Case |
|--------|------|----------|
| Terminal | `term-missing` | Quick review in CI logs |
| HTML | `html:reports/coverage-html` | Browsable local report |
| XML | `xml:reports/coverage.xml` | CI artifact, third-party integrations |

---

## Alternatives Comparison

| Concern | Recommended | Alternative | Notes |
|---------|-------------|-------------|-------|
| Linting + formatting | **Ruff** | Black + isort + flake8 + pyupgrade | Ruff replaces all four with a single, faster tool |
| Security scanning | **Bandit** | Semgrep | Semgrep is more powerful but heavier; Bandit covers Python-specific issues well |
| Testing | **pytest** | unittest | pytest has better output, fixtures, plugins, and is the community standard |

If your team already uses Semgrep for multi-language security scanning, you can use it instead of Bandit. The key is to have at least one security scanner running in CI.

---

## Reference Configuration

A complete working `pyproject.toml` with all tools configured is available at:

```
examples/pyproject.toml
```

This file can be copied into new projects as a starting point and adjusted for team-specific needs (package name, Python version, coverage threshold).
