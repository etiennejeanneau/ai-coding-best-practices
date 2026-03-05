# Dev Containers for AI-Assisted Development

This section describes how to use development containers (devcontainers) to provide a consistent, pre-configured environment for AI-assisted development. This is a **next step** beyond the tooling described in sections 01-08 -- once your team has settled on its quality gates and tooling, packaging them into a container eliminates setup friction entirely.

---

## Why Dev Containers Matter

### The onboarding problem

Every tool in this guide -- Ruff, Bandit, complexipy, pre-commit, Terraform, TFLint, detect-secrets, commitizen -- requires installation and configuration. On a fresh machine, setting up the full stack takes 30-60 minutes. On Windows, some tools (Terraform hooks, shell-based CI scripts) require WSL or Docker to work at all.

A devcontainer turns that into: open the repo, click "Reopen in Container", start coding.

### The AI agent sandboxing problem

AI agents execute code, install packages, and modify files. Running them on your host machine means they have access to your SSH keys, cloud credentials, browser sessions, and every other repo on disk. A container provides isolation by default -- the agent can only see what you mount.

This is especially relevant for agents that run shell commands (Claude Code, Cursor Agent, Cline) as opposed to agents that only suggest code (Copilot completions).

---

## What Exists Today

| Solution | Focus | What it provides |
|----------|-------|------------------|
| [Claude Code devcontainer](https://github.com/anthropics/claude-code/blob/main/.devcontainer/Dockerfile) | Security | Reference Dockerfile + `init-firewall.sh` for network sandboxing (whitelist-only outbound) |
| [Trail of Bits claude-code-config](https://github.com/trailofbits/claude-code-config) | Quality | Global CLAUDE.md with code quality hard limits and language-specific toolchains |
| [Devcontainer Features](https://containers.dev/features) | Composability | Snap-together features: `terraform`, `python`, `pre-commit`, `github-cli`, etc. |
| [AWS Terraform Dev Container](https://github.com/awslabs/aws-terraform-dev-container) | IaC | AWS-specific container with Terraform, TFLint, and AWS CLI pre-installed |
| [VS Code Dev Containers](https://code.visualstudio.com/docs/devcontainers/containers) | Ecosystem | VS Code integration, port forwarding, extension installation inside the container |

### The gap

None of the above provides a single, opinionated image that ships with the full quality gate stack described in this guide. The existing solutions are either security-focused (firewall sandbox), tool-specific (AWS Terraform), or composable but assembly-required (devcontainer features).

---

## Recommended Architecture

### Option A: Devcontainer Features (composable, no custom Dockerfile)

Use the devcontainer spec's feature system to assemble the environment declaratively. This works well if your base image already has most of what you need.

```jsonc
// .devcontainer/devcontainer.json
{
  "name": "AI Dev Environment",
  "image": "mcr.microsoft.com/devcontainers/python:3.11",

  "features": {
    "ghcr.io/devcontainers/features/terraform:1": {
      "version": "latest",
      "tflint": "latest"
    },
    "ghcr.io/devcontainers/features/github-cli:1": {},
    "ghcr.io/prulloac/devcontainer-features/pre-commit:1": {}
  },

  // Install Python quality tools after container creation
  "postCreateCommand": "pip install ruff bandit complexipy pytest pytest-cov pytest-mock detect-secrets commitizen && pre-commit install && pre-commit install --hook-type commit-msg",

  "customizations": {
    "vscode": {
      "extensions": [
        "charliermarsh.ruff",
        "ms-python.python",
        "hashicorp.terraform",
        "github.copilot"
      ]
    }
  }
}
```

**Pros:** No Dockerfile to maintain, features auto-update, works with GitHub Codespaces out of the box.

**Cons:** `postCreateCommand` runs on every container rebuild (slower). Pre-commit hook caches are not pre-warmed.

### Option B: Custom Dockerfile (batteries-included)

Build a custom image with everything pre-installed, including pre-warmed pre-commit hook caches. This is faster at startup but requires maintaining the Dockerfile.

```dockerfile
# .devcontainer/Dockerfile
FROM mcr.microsoft.com/devcontainers/python:3.11

# Terraform
ARG TERRAFORM_VERSION=1.9.0
RUN curl -fsSL https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip \
    -o /tmp/terraform.zip \
    && unzip /tmp/terraform.zip -d /usr/local/bin/ \
    && rm /tmp/terraform.zip

# TFLint
RUN curl -fsSL https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash

# GitHub CLI
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | tee /etc/apt/sources.list.d/github-cli.list > /dev/null \
    && apt-get update && apt-get install -y gh && rm -rf /var/lib/apt/lists/*

# Python quality tools
RUN pip install --no-cache-dir \
    ruff \
    bandit[toml] \
    complexipy \
    pre-commit \
    commitizen \
    detect-secrets \
    pytest \
    pytest-cov \
    pytest-mock \
    pytest-asyncio

# Pre-warm pre-commit hook caches (optional, requires a config file)
# COPY .pre-commit-config.yaml /tmp/.pre-commit-config.yaml
# RUN cd /tmp && git init && pre-commit install-hooks && rm -rf /tmp/.git
```

```jsonc
// .devcontainer/devcontainer.json
{
  "name": "AI Dev Environment",
  "build": {
    "dockerfile": "Dockerfile"
  },
  "postCreateCommand": "pre-commit install && pre-commit install --hook-type commit-msg",
  "customizations": {
    "vscode": {
      "extensions": [
        "charliermarsh.ruff",
        "ms-python.python",
        "hashicorp.terraform",
        "github.copilot"
      ]
    }
  }
}
```

**Pros:** Instant startup, everything cached, fully reproducible.

**Cons:** Dockerfile maintenance, image size (~1-2 GB), version pinning required.

### Which option to choose

| Factor | Option A (Features) | Option B (Dockerfile) |
|--------|--------------------|-----------------------|
| Setup effort | Low | Medium |
| Startup speed | Slower (installs on create) | Fast (pre-cached) |
| Maintenance | Features auto-update | Manual version bumps |
| GitHub Codespaces | Native support | Supported (with prebuilds) |
| Team size < 5 | Good fit | Overkill |
| Team size > 10 | Consider B | Good fit |

---

## Network Sandboxing for AI Agents

When running AI agents that execute shell commands (Claude Code, Cursor Agent, Cline), consider restricting outbound network access from the container. Claude Code's reference setup includes an `init-firewall.sh` that:

- Allows DNS (port 53) and HTTPS (port 443) to whitelisted domains only
- Allows SSH (port 22) for git operations
- Blocks all other outbound traffic

This prevents an AI agent from exfiltrating code or credentials to unexpected endpoints.

To add this to your devcontainer:

```jsonc
{
  "initializeCommand": "chmod +x .devcontainer/init-firewall.sh",
  "postStartCommand": "sudo .devcontainer/init-firewall.sh",
  "runArgs": ["--cap-add=NET_ADMIN"],
  "remoteUser": "vscode"
}
```

The `--cap-add=NET_ADMIN` flag is required for iptables rules inside the container.

### Suggested whitelist

| Domain | Purpose |
|--------|---------|
| `api.anthropic.com` | Claude API |
| `api.openai.com` | OpenAI API (Copilot) |
| `github.com` | Git operations |
| `pypi.org`, `files.pythonhosted.org` | pip install |
| `registry.terraform.io` | Terraform providers |
| `releases.hashicorp.com` | Terraform binaries |

---

## GitHub Codespaces Integration

If your organization uses GitHub Codespaces, the devcontainer configuration works out of the box. For faster startup with Option B, configure [Codespaces prebuilds](https://docs.github.com/en/codespaces/prebuilding-your-codespaces/configuring-prebuilds) to build the image on push to `main` or `develop`.

Prebuilds eliminate the `postCreateCommand` wait time entirely -- the developer opens a Codespace and gets a fully ready environment in seconds.

---

## What This Enables

With a devcontainer in place, the onboarding experience becomes:

1. Clone the repo (or open in Codespaces)
2. "Reopen in Container" (VS Code) or `devcontainer up` (CLI)
3. Start coding -- all tools installed, hooks active, agent sandboxed

This is the natural next step after adopting the practices in sections 01-08. The devcontainer ensures that every developer and every AI agent runs in the same environment with the same quality gates, regardless of their host OS.

---

## References

- [Claude Code devcontainer reference](https://code.claude.com/docs/en/devcontainer)
- [VS Code Dev Containers documentation](https://code.visualstudio.com/docs/devcontainers/containers)
- [Devcontainer Features registry](https://containers.dev/features)
- [GitHub Codespaces prebuilds](https://docs.github.com/en/codespaces/prebuilding-your-codespaces/configuring-prebuilds)
- [Running AI Agents in Devcontainers - Andrea Bizzotto](https://codewithandrea.com/articles/run-ai-agents-inside-devcontainer/)
- [Using Claude Code Safely with Dev Containers - Masato Naka](https://nakamasato.medium.com/using-claude-code-safely-with-dev-containers-b46b8fedbca9)
- [Trail of Bits claude-code-config](https://github.com/trailofbits/claude-code-config)
