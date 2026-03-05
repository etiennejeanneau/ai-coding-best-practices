# TFLint configuration
# https://github.com/terraform-linters/tflint
#
# Choose ONE provider plugin below based on your cloud platform.
# Comment out or remove the others.

config {
  call_module_type = "all"
  force = false
  disabled_by_default = false
}

# --- Choose your cloud provider plugin ---

# AWS
# plugin "aws" {
#   enabled = true
#   version = "0.32.0"
#   source  = "github.com/terraform-linters/tflint-ruleset-aws"
# }

# Azure
# plugin "azurerm" {
#   enabled = true
#   version = "0.25.1"
#   source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
# }

# Google Cloud
# plugin "google" {
#   enabled = true
#   version = "0.28.0"
#   source  = "github.com/terraform-linters/tflint-ruleset-google"
# }

# --- General Terraform rules ---

rule "terraform_deprecated_interpolation" {
  enabled = true
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_comment_syntax" {
  enabled = false  # Allow both // and # comment styles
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

rule "terraform_required_version" {
  enabled = false  # Enable if you want to enforce version constraints in all modules
}

rule "terraform_required_providers" {
  enabled = true
}

rule "terraform_unused_required_providers" {
  enabled = false  # Providers may be required at root level even if unused in submodules
}

rule "terraform_standard_module_structure" {
  enabled = false  # Enable if all modules follow standard structure (main.tf, variables.tf, outputs.tf)
}
