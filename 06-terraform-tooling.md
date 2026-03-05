# Terraform Tooling Guide

This guide covers the recommended tooling for Terraform projects. All tools are cloud-agnostic and work with any provider.

---

## terraform fmt

`terraform fmt` enforces the canonical HCL formatting style. Run it in check mode in CI to catch unformatted files.

```bash
terraform fmt -check -recursive
```

- `-check` makes the command exit with a non-zero code if files need formatting (CI-friendly).
- `-recursive` checks all subdirectories, not just the current directory.

Locally, developers can run `terraform fmt -recursive` to auto-fix formatting before committing.

---

## terraform validate

`terraform validate` checks configuration syntax and internal consistency (e.g., missing required arguments, type mismatches) without accessing any cloud provider.

```bash
# Initialize without backend (no cloud credentials needed)
terraform init -backend=false

# Validate
terraform validate
```

The `-backend=false` flag is critical for CI: it skips backend configuration so validation runs without cloud credentials or state access. This makes it safe and fast to run on every PR.

---

## TFLint

[TFLint](https://github.com/terraform-linters/tflint) catches errors that `terraform validate` misses, including provider-specific issues, naming conventions, and best practice violations.

### Configuration: `.tflint.hcl`

```hcl
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# -------------------------------------------------------
# Provider plugin: uncomment the one matching your cloud.
# Only one is typically needed per project.
# -------------------------------------------------------

# AWS
# plugin "aws" {
#   enabled = true
#   version = "0.31.0"
#   source  = "github.com/terraform-linters/tflint-ruleset-aws"
# }

# Azure
# plugin "azurerm" {
#   enabled = true
#   version = "0.26.0"
#   source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
# }

# GCP
# plugin "google" {
#   enabled = true
#   version = "0.28.0"
#   source  = "github.com/terraform-linters/tflint-ruleset-google"
# }

# --------------------------
# Recommended rules
# --------------------------

rule "terraform_deprecated_interpolation" {
  enabled = true
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_documented_outputs" {
  enabled = true
}

rule "terraform_documented_variables" {
  enabled = true
}

rule "terraform_typed_variables" {
  enabled = true
}

rule "terraform_naming_convention" {
  enabled = true
}

rule "terraform_required_providers" {
  enabled = true
}

# --------------------------
# Optional rules to consider
# --------------------------

# rule "terraform_comment_syntax" {
#   enabled = true
# }

# rule "terraform_required_version" {
#   enabled = true
# }

# rule "terraform_standard_module_structure" {
#   enabled = true
# }

# Provider-specific: enforce tagging on all resources.
# Requires the provider plugin to be enabled.
# rule "resource_missing_tags" {
#   enabled = true
#   tags = ["Environment", "Project", "Owner"]
# }
```

### Recommended Rules Explained

| Rule | Purpose |
|------|---------|
| `terraform_deprecated_interpolation` | Flag legacy `"${var.x}"` syntax that should be `var.x` |
| `terraform_unused_declarations` | Detect variables and locals that are declared but never used |
| `terraform_documented_outputs` | Require `description` on all outputs |
| `terraform_documented_variables` | Require `description` on all variables |
| `terraform_typed_variables` | Require explicit `type` on all variables |
| `terraform_naming_convention` | Enforce `snake_case` naming for resources, variables, outputs |
| `terraform_required_providers` | Ensure all providers have version constraints |

### Running TFLint

```bash
# Initialize plugins
tflint --init

# Run linting
tflint --recursive
```

---

## Cross-Platform Considerations

Terraform tooling has platform-specific friction, especially on Windows:

- **`terraform fmt` and `terraform validate`** work natively on all platforms.
- **TFLint** has native Windows binaries and works without Docker.
- **Pre-commit hooks** for Terraform often depend on Docker or WSL, which not all team members have configured.

**Recommendation for Windows-heavy teams**: Run all IaC validation exclusively in CI. Do not require local pre-commit hooks for Terraform. Developers can optionally run `terraform fmt` and `terraform validate` locally, but the CI pipeline is the authoritative gate.

---

## IaC Plan as PR Comment

When a PR touches infrastructure code, automatically run `terraform plan` and post the results as a PR comment. This gives reviewers visibility into what will change before merging.

### Pattern

1. **Trigger**: Run on PRs that modify files under `infra/**` (or your infrastructure directory).
2. **Plan**: Execute `terraform plan -no-color -out=tfplan` in the CI environment.
3. **Comment**: Post a PR comment with a summary table and collapsible full output.

### Example PR Comment Format

```markdown
### Terraform Plan Summary

| Action  | Count |
|---------|-------|
| Add     | 3     |
| Change  | 1     |
| Destroy | 0     |

<details>
<summary>Full plan output (click to expand)</summary>

```
[full terraform plan output here]
```

</details>
```

### Implementation Notes

- Use `-no-color` so the output renders cleanly in markdown.
- If the plan fails, post the error output as the comment so the author sees it without digging through CI logs.
- Consider using a bot account or CI token so the comment is clearly automated.
- Update the same comment on subsequent pushes rather than creating new ones to avoid comment sprawl.

---

## Security Scanning

Static analysis tools catch security misconfigurations in Terraform code (e.g., public S3 buckets, open security groups, unencrypted storage).

### Alternatives

| Tool | Notes |
|------|-------|
| **Checkov** | Python-based, broad policy coverage, supports custom policies. Good default choice. |
| **tfsec / Trivy** | tfsec is now part of Trivy. Fast, Go-based, good for Terraform-specific scanning. |

Either tool works well. Pick one and integrate it into CI. The important thing is that security scanning happens automatically on every PR, not manually.

```bash
# Checkov
checkov -d infra/ --framework terraform

# Trivy (includes former tfsec)
trivy config infra/
```

---

## Reference Configuration

A complete working `.tflint.hcl` with all recommended rules is available at:

```
examples/.tflint.hcl
```

Copy this file into the root of your Terraform project (or the `infra/` directory) and uncomment the provider plugin matching your cloud.
