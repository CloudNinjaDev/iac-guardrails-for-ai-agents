# IaC Guardrails for AI Agents

**Stop AI coding agents from shipping insecure Terraform or touching live infrastructure, using one `AGENTS.md`, one hook, one script and one reusable CI workflow.**

[![Sponsor](https://img.shields.io/badge/Sponsor-%E2%9D%A4-ea4aaa?style=for-the-badge&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/CloudNinjaDev)
[![GitHub Sponsors](https://img.shields.io/github/sponsors/CloudNinjaDev?style=for-the-badge&logo=githubsponsors&label=Sponsors)](https://github.com/sponsors/CloudNinjaDev)
[![Stars](https://img.shields.io/github/stars/CloudNinjaDev/iac-guardrails-for-ai-agents?style=for-the-badge)](https://github.com/CloudNinjaDev/iac-guardrails-for-ai-agents/stargazers)
[![ci](https://img.shields.io/github/actions/workflow/status/CloudNinjaDev/iac-guardrails-for-ai-agents/ci.yml?style=for-the-badge&label=ci)](https://github.com/CloudNinjaDev/iac-guardrails-for-ai-agents/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue?style=for-the-badge)](LICENSE)

Agents like Claude Code, Codex, Cursor and Copilot write Terraform quickly, and that includes public S3 buckets, `0.0.0.0/0` SSH, hardcoded DB passwords and `terraform apply -auto-approve`. This repo adds four layers of defense:

| Layer | File | What it does |
|---|---|---|
| 1. Instructions | [`AGENTS.md`](AGENTS.md) | Hard rules + secure defaults the agent reads before writing IaC |
| 2. Runtime block | [`hooks/block-dangerous-iac.py`](hooks/block-dangerous-iac.py) | Claude Code `PreToolUse` hook that blocks `apply`, `destroy`, state edits, `cdk deploy` and `pulumi up` |
| 3. Self-check | [`scripts/guardrail.sh`](scripts/guardrail.sh) | One command (fmt, validate, tflint, hardcoded-secret check, checkov, trivy) that ends in a clear `GUARDRAILS: PASS/FAIL` line agents can parse |
| 4. Merge gate | [`iac-guardrails.yml`](.github/workflows/iac-guardrails.yml) | Reusable GitHub Actions workflow with pinned scanner versions |

The CI in this repo proves the gate works: [`examples/bad`](examples/bad) (public bucket, open SSH, plaintext password, unencrypted public RDS) **must fail**, and [`examples/good`](examples/good) **must pass**.

## Quick start

**1. Add the rules for your agent**

```bash
curl -fsSL https://raw.githubusercontent.com/CloudNinjaDev/iac-guardrails-for-ai-agents/main/AGENTS.md >> AGENTS.md
```

The rules expect the scanner to be cloned at `.guardrails/` (step 3).

**2. Gate PRs (any repo)**

```yaml
# .github/workflows/iac.yml
name: iac
on: [pull_request]
permissions:
  contents: read
jobs:
  guardrails:
    uses: CloudNinjaDev/iac-guardrails-for-ai-agents/.github/workflows/iac-guardrails.yml@main
    with:
      working-directory: infra
```

**3. Let the agent self-check locally**

```bash
git clone --depth 1 https://github.com/CloudNinjaDev/iac-guardrails-for-ai-agents .guardrails
echo ".guardrails/" >> .gitignore
.guardrails/scripts/guardrail.sh infra
```

Requires `terraform`, `tflint`, `checkov`, `trivy` (`brew install terraform tflint checkov trivy`).

**4. Block live-infra commands in Claude Code**

Commit the hook into your repo, so it works for every teammate even without the `.guardrails` clone:

```bash
mkdir -p .claude/hooks
cp .guardrails/hooks/block-dangerous-iac.py .claude/hooks/
```

Then merge [`hooks/claude-settings.json`](hooks/claude-settings.json) into `.claude/settings.json`. Blocked commands exit with code 2, and the agent is told to run the guardrails and `plan` instead.

**5. (Optional) pre-commit**

```bash
cp .guardrails/.pre-commit-config.yaml . && pre-commit install
```

## What gets caught

Running `scripts/guardrail.sh examples/bad` reports 15 checkov failures and 8 HIGH/CRITICAL trivy misconfigurations, including:

- S3 bucket with public access block disabled
- Security group allowing SSH from `0.0.0.0/0`
- RDS instance publicly accessible and unencrypted, with no deletion protection, IAM auth or log exports
- Hardcoded database password

Every suppression in `examples/good` carries an inline justification. Agents are told to follow the same rule.

## Roadmap

- OpenTofu + Terragrunt support in `guardrail.sh`
- Kubernetes manifests / Helm (checkov + trivy)
- Policy-as-code (OPA/Conftest) pack for org-specific rules
- Hooks for more agents as their hook APIs stabilize

PRs welcome.

## Support

If this keeps an agent from leaking a bucket, ⭐ **star the repo** and consider [sponsoring](https://github.com/sponsors/CloudNinjaDev).

## License

[MIT](LICENSE)
