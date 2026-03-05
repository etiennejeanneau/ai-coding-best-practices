# 02 - CI/CD Pipelines

## Four-Workflow Architecture

Separate concerns into distinct workflows. Each workflow has a clear trigger and responsibility.

### 1. Code Quality (PR + push to protected branches)

**Trigger:** Pull request opened/updated, push to `develop`, `nonprod`, `staging`, `main`.

**Purpose:** Verify that code meets quality standards before and after merge.

**Steps:**

```yaml
# Pseudocode -- adapt to your CI platform
name: Code Quality

on:
  pull_request:
  push:
    branches: [develop, nonprod, staging, main]

jobs:
  quality:
    runs-on: ubuntu-latest
    steps:
      # Checkout code
      - uses: actions/checkout@v4

      # Set up Python
      - uses: actions/setup-python@v5
        with:
          python-version: "3.12"

      # Install dependencies
      - run: pip install -r requirements-dev.txt

      # Lint
      - run: ruff check .

      # Format check (non-destructive)
      - run: ruff format --check .

      # Security scan
      - run: bandit -r src/ -c pyproject.toml

      # Tests with coverage
      - run: pytest --cov=src --cov-report=xml --cov-fail-under=80

      # Optional: upload coverage to Codecov or similar
      # - uses: codecov/codecov-action@v4
      #   with:
      #     file: coverage.xml
```

### 2. Quality Gate (PR to develop)

**Trigger:** Pull request targeting `develop` (or your primary integration branch).

**Purpose:** Enforce process standards that go beyond code quality.

**Steps:**

```yaml
name: Quality Gate

on:
  pull_request:
    branches: [develop]

jobs:
  gate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0

      # Validate branch naming convention
      - name: Check branch name
        run: |
          BRANCH="${{ github.head_ref }}"
          # Customize TICKET_PATTERN for your project (e.g., STRY[0-9]+, PROJ-[0-9]+, #[0-9]+)
          TICKET_PATTERN="TICKET-[0-9]+"
          PATTERN="^((feat|hotfix)/${TICKET_PATTERN}/[a-z0-9-]+|(chore|fix|docs|refactor)/[a-z0-9-]+)$"
          if [[ ! "$BRANCH" =~ $PATTERN ]]; then
            echo "Branch name '$BRANCH' does not match pattern: $PATTERN"
            exit 1
          fi

      # Validate conventional commits
      - name: Check commit messages
        run: |
          COMMITS=$(git log --format="%s" origin/${{ github.base_ref }}..${{ github.sha }})
          PATTERN="^(feat|fix|hotfix|docs|style|refactor|test|chore)(\(.+\))?: .+"
          while IFS= read -r msg; do
            if [[ ! "$msg" =~ $PATTERN ]]; then
              echo "Non-conventional commit: $msg"
              exit 1
            fi
          done <<< "$COMMITS"

      # Check CHANGELOG was updated
      - name: Check CHANGELOG
        run: |
          if ! git diff --name-only origin/${{ github.base_ref }} | grep -q "CHANGELOG.md"; then
            echo "CHANGELOG.md was not updated in this PR"
            exit 1
          fi
```

### 3. IaC Plan on PR

**Trigger:** Pull request that modifies Terraform files.

**Purpose:** Show infrastructure changes before they are applied. Post a summary as a PR comment.

```yaml
name: Terraform Plan

on:
  pull_request:
    paths:
      - "infra/**"
      - "*.tf"

jobs:
  plan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: hashicorp/setup-terraform@v3

      # Authenticate to your cloud provider
      # - name: Configure cloud credentials
      #   This is cloud-specific. Use OIDC, service principals,
      #   or your provider's recommended CI authentication method.

      - name: Terraform Init
        run: terraform init
        working-directory: infra/

      - name: Terraform Plan
        id: plan
        run: terraform plan -no-color -out=tfplan 2>&1 | tee plan_output.txt
        working-directory: infra/

      - name: Parse plan summary
        id: summary
        run: |
          ADD=$(grep -oP '\d+ to add' plan_output.txt || echo "0 to add")
          CHANGE=$(grep -oP '\d+ to change' plan_output.txt || echo "0 to change")
          DESTROY=$(grep -oP '\d+ to destroy' plan_output.txt || echo "0 to destroy")
          echo "summary=$ADD, $CHANGE, $DESTROY" >> $GITHUB_OUTPUT

      - name: Post PR comment
        uses: actions/github-script@v7
        with:
          script: |
            const summary = `${{ steps.summary.outputs.summary }}`;
            const body = `## Terraform Plan Summary\n\n` +
              `| Action | Count |\n` +
              `|--------|-------|\n` +
              `| Add | ${summary.split(',')[0].trim()} |\n` +
              `| Change | ${summary.split(',')[1].trim()} |\n` +
              `| Destroy | ${summary.split(',')[2].trim()} |\n\n` +
              `Status: Plan succeeded`;
            github.rest.issues.createComment({
              issue_number: context.issue.number,
              owner: context.repo.owner,
              repo: context.repo.repo,
              body: body
            });
```

### 4. Deploy

**Trigger:** Push to protected branches or tag creation.

**Purpose:** Deploy to the correct environment based on branch or tag.

```yaml
name: Deploy

on:
  push:
    branches: [develop, nonprod, staging, main]
    tags: ["v*"]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Determine environment
        id: env
        run: |
          REF="${GITHUB_REF}"
          if [[ "$REF" == "refs/heads/develop" ]]; then
            echo "environment=dev" >> $GITHUB_OUTPUT
          elif [[ "$REF" == "refs/heads/nonprod" || "$REF" == "refs/heads/staging" ]]; then
            echo "environment=staging" >> $GITHUB_OUTPUT
          elif [[ "$REF" == "refs/heads/main" ]]; then
            echo "environment=prod" >> $GITHUB_OUTPUT
          elif [[ "$REF" =~ refs/tags/v[0-9]+\.[0-9]+\.[0-9]+-(rc|beta) ]]; then
            echo "environment=staging" >> $GITHUB_OUTPUT
          elif [[ "$REF" =~ refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            echo "environment=prod" >> $GITHUB_OUTPUT
          fi

      # Authenticate to your cloud provider
      # - name: Configure cloud credentials
      #   Use environment-specific credentials based on ${{ steps.env.outputs.environment }}

      # Deploy steps are project-specific
      - name: Deploy to ${{ steps.env.outputs.environment }}
        run: |
          echo "Deploying to ${{ steps.env.outputs.environment }}"
          # Add your deployment commands here
```

---

## Environment Mapping

| Source | Environment | Notes |
|--------|-------------|-------|
| `develop` branch | dev | Integration testing |
| `nonprod` or `staging` branch | staging | Pre-production validation |
| `main` branch | prod | Production |
| Tag `v*.*.*-rc*` | staging | Release candidate validation |
| Tag `v*.*.*-beta.*` | staging | Early validation |
| Tag `v*.*.*` (no suffix) | prod | Production release |

---

## SonarQube Is Optional

SonarQube provides centralized quality dashboards, but it requires infrastructure and licensing. For many teams, the following free alternatives provide equivalent coverage:

| SonarQube Feature | Free Alternative | Configuration |
|-------------------|-----------------|---------------|
| Code coverage gate | `pytest --cov-fail-under=80` | Set threshold in `pyproject.toml` |
| Linting | Ruff | See [05 - Python Tooling](05-python-tooling.md) |
| Security scanning | Bandit | Configured via `pyproject.toml` |
| Coverage reporting | Codecov (free for open source) | Upload `coverage.xml` in CI |
| Quality dashboard | CI pipeline badges + PR checks | Native to most CI platforms |

If your organization already runs SonarQube, integrate it. If not, the tools above provide a strong quality baseline without additional infrastructure.

---

## Runner Selection

Use `ubuntu-latest` (or the equivalent default Linux runner on your CI platform) unless you have a specific reason to use custom runners. Default runners are:

- **Maintained by the platform** -- no patching or updates required.
- **Pre-installed with common tools** -- Python, Node.js, Terraform, Docker.
- **Ephemeral** -- clean environment for every job, no state leakage.

Custom or self-hosted runners add operational overhead. Reserve them for cases where you need private network access, GPU resources, or specific hardware.

---

## Cloud-Agnostic Authentication

The workflow examples above include placeholder comments for cloud authentication. Each cloud provider has a recommended approach for CI/CD:

```yaml
# Example placeholder -- replace with your provider's approach
- name: Configure cloud credentials
  # Option A: OIDC federation (recommended for most providers)
  # Option B: Service principal with secrets stored in CI secret store
  # Option C: Managed identity (if runner is within the cloud environment)
```

Store credentials in your CI platform's secret management system. Never hardcode credentials in workflow files.

---

## Reference Files

See [`examples/github-actions/`](examples/github-actions/) for complete, copy-paste-ready workflow files:

- `code-quality.yaml` -- Code quality checks
- `quality-gate.yaml` -- Branch naming and commit validation
- `terraform-plan.yaml` -- IaC plan with PR comments
- `deploy.yaml` -- Branch and tag-based deployment
