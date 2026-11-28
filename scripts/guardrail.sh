#!/usr/bin/env bash
# Run every IaC guardrail against a Terraform directory. Exit non-zero on any finding.
# Usage: scripts/guardrail.sh <terraform-dir>
# Designed for AI agents: one command, deterministic output, clear PASS/FAIL line.
set -uo pipefail

DIR="${1:?usage: guardrail.sh <terraform-dir>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0

step() { printf '\n== %s\n' "$1"; }
need() { command -v "$1" >/dev/null || { echo "missing tool: $1 (see README#install)"; exit 127; }; }
for t in terraform tflint checkov trivy; do need "$t"; done

step "terraform fmt"
terraform fmt -check -recursive "$DIR" || fail=1

step "terraform validate"
( cd "$DIR" && terraform init -backend=false -input=false >/dev/null && terraform validate -no-color ) || fail=1

step "tflint"
tflint --config "$ROOT/.tflint.hcl" --chdir "$DIR" --format compact || fail=1

step "hardcoded secrets"
# Literal values assigned to secret-like arguments in .tf / .tfvars (variables and references are fine).
if grep -rnEi --include='*.tf' --include='*.tfvars' \
  '^[[:space:]]*[a-z_]*(password|secret|token|access_key|private_key|api_key)[a-z_]*[[:space:]]*=[[:space:]]*"[^"$]{4,}"' "$DIR"; then
  echo "hardcoded secret-like value found: use a sensitive variable, Secrets Manager/SSM, or manage_master_user_password"
  fail=1
fi

step "checkov"
checkov --config-file "$ROOT/.checkov.yaml" -d "$DIR" || fail=1

step "trivy config"
trivy config --config "$ROOT/trivy.yaml" --quiet "$DIR" || fail=1

echo
if [[ $fail -eq 0 ]]; then echo "GUARDRAILS: PASS ($DIR)"; else echo "GUARDRAILS: FAIL ($DIR)"; fi
exit $fail
