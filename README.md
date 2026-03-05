# AI Coding Best Practices

## Why This Matters

AI agents generate code faster than humans ever could. A developer paired with an AI assistant can produce hundreds of lines of code in a single session -- entire modules, infrastructure configurations, and test suites in minutes rather than days. This speed is transformative, but it comes with a cost: **more code generated per unit of time means more potential defects per unit of time**.

Without guardrails, AI-assisted development amplifies both productivity and risk. The practices in this guide exist to capture quality issues **before** they reach production, ensuring that AI-generated code meets the same standards as human-written code.

## Core Principles

### 1. Shift Left

Catch problems as early as possible. A formatting issue caught at commit time costs seconds; the same issue caught in a PR review costs minutes of human attention; caught in production, it is a symptom of a broken quality process.

### 2. Automate What AI Gets Wrong

AI agents make predictable categories of mistakes: inconsistent formatting, missing type hints, overly broad exception handling, hardcoded secrets, non-conventional commit messages. Every recurring mistake should become an automated check, not a review comment.

### 3. Small PRs via Story Decomposition

AI agents work best with focused, well-scoped tasks. Large stories produce large PRs that are difficult to review and risky to merge. Decompose stories into small, independently deliverable units of work. Each unit should produce a PR that a reviewer can understand in under 15 minutes.

### 4. Agent Instructions = Living Coding Standard

Your AI agent instruction file (CLAUDE.md, .cursorrules, copilot-instructions.md, or equivalent) **is** your coding standard. Keep it updated, version-controlled, and aligned with the automated checks in your pipeline. When you add a new linting rule, update the agent instructions to match.

---

## Quick-Start Checklist

Implement in this order. Each item builds on the previous ones.

| # | Action | Guide |
|---|--------|-------|
| 1 | Install `pre-commit` and configure hooks | [01 - Pre-commit Hooks](01-pre-commit-hooks.md) |
| 2 | Set up Ruff for Python linting and formatting | [05 - Python Tooling](05-python-tooling.md) |
| 3 | Add Bandit for security scanning | [05 - Python Tooling](05-python-tooling.md) |
| 4 | Configure conventional commits | [03 - Git Flow and Branching](03-git-flow-and-branching.md) |
| 5 | Set up CI code quality workflow | [02 - CI/CD Pipelines](02-ci-cd-pipelines.md) |
| 6 | Set up CI quality gate workflow | [02 - CI/CD Pipelines](02-ci-cd-pipelines.md) |
| 7 | Define branching strategy | [03 - Git Flow and Branching](03-git-flow-and-branching.md) |
| 8 | Create AI agent instruction file | [07 - AI Agent Configuration](07-ai-agent-configuration.md) |
| 9 | Adopt story decomposition for AI work | [08 - Story Writing with AI](08-story-writing-with-ai.md) |
| 10 | Implement release management | [04 - Release Management](04-release-management.md) |

---

## Table of Contents

| Section | Title | Description |
|---------|-------|-------------|
| [01](01-pre-commit-hooks.md) | Pre-commit Hooks | Local quality gates that run before every commit |
| [02](02-ci-cd-pipelines.md) | CI/CD Pipelines | Workflow architecture for code quality, gating, and deployment |
| [03](03-git-flow-and-branching.md) | Git Flow and Branching | Branch naming, conventional commits, and merge strategy |
| [04](04-release-management.md) | Release Management | Semantic versioning, changelogs, hotfixes, and rollbacks |
| [05](05-python-tooling.md) | Python Tooling | Ruff, Bandit, pytest, and related configuration |
| [06](06-terraform-tooling.md) | Terraform Tooling | fmt, validate, tflint, and IaC pipeline patterns |
| [07](07-ai-agent-configuration.md) | AI Agent Configuration | Writing and maintaining AI agent instruction files |
| [08](08-story-writing-with-ai.md) | Story Writing with AI | Breaking work into AI-friendly, reviewable units |
| [09](09-dev-containers.md) | Dev Containers | Containerized environments for consistent tooling and agent sandboxing |

### Examples

The `examples/` directory contains ready-to-use configuration files:

- [`examples/.pre-commit-config.yaml`](examples/.pre-commit-config.yaml) -- Pre-commit hook configuration
- [`examples/pyproject.toml`](examples/pyproject.toml) -- Ruff, Bandit, and pytest configuration
- [`examples/.tflint.hcl`](examples/.tflint.hcl) -- TFLint configuration (multi-cloud)
- [`examples/.commitlintrc.json`](examples/.commitlintrc.json) -- Conventional commit configuration
- [`examples/copilot-instructions.md`](examples/copilot-instructions.md) -- AI agent instruction template
- [`examples/CHANGELOG-template.md`](examples/CHANGELOG-template.md) -- Changelog template
- [`examples/github-actions/`](examples/github-actions/) -- CI/CD workflow templates

---

## How to Use This Guide

1. **Starting a new project?** Follow the quick-start checklist top to bottom.
2. **Improving an existing project?** Read the sections relevant to your gaps. Each section is self-contained.
3. **Onboarding a new team member?** Have them read sections 01, 03, and 07 first.
4. **Setting up AI-assisted development?** Start with section 07 (Agent Instructions) and section 08 (Story Decomposition), then work backwards through the tooling sections.

## Contributing

This is a living document. If you find a pattern that works, open a PR. If an AI agent keeps making a mistake that is not covered here, add a check and update the relevant section.
