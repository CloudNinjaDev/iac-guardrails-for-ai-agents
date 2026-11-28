# Infrastructure-as-Code Rules for AI Agents

These rules apply to any agent that reads or writes Terraform, OpenTofu, CloudFormation, CDK or Pulumi.

## Hard rules (never break these)

1. **Never change live infrastructure.** Don't run `apply`, `destroy`, `import`, `state rm|mv|push`,
   `force-unlock`, `-auto-approve`, `cdk deploy|destroy`, `pulumi up|destroy` or CloudFormation
   create/update/delete. Stop at `plan` and hand the result to a human.
2. **Never put secrets in code.** No passwords, keys or tokens in `.tf`, `.tfvars` or examples. Use
   `manage_master_user_password = true`, Secrets Manager / SSM, or `sensitive = true` variables
   with no default.
3. **Never open to the world.** `0.0.0.0/0` / `::/0` ingress is allowed only on 80/443 behind a load
   balancer or CDN, and every such case needs an inline justification comment.
4. **Never weaken an existing control** (encryption, public-access block, logging, deletion
   protection, MFA, IAM boundaries) unless the human explicitly asks for it in this task.
5. **Never suppress a finding silently.** Every `#checkov:skip` / `trivy:ignore` needs a reason
   on the same line, and you must mention it in your summary to the human.

## Secure defaults to apply

| Resource | Default |
|---|---|
| S3 | Public access block (all 4 true), `BucketOwnerEnforced`, versioning, SSE-KMS, TLS-only bucket policy |
| RDS / Aurora | `storage_encrypted`, `publicly_accessible = false`, `deletion_protection`, managed master password, backups ≥ 7 days, IAM auth |
| Security groups | Least-privilege ingress by SG reference, no SSH/RDP from internet (use SSM Session Manager) |
| IAM | No `*` actions on `*` resources, prefer roles + OIDC over access keys |
| KMS | `enable_key_rotation = true` |
| Logging | CloudTrail, VPC flow logs and ALB access logs on |
| Terraform | Pinned provider versions, remote state with locking + encryption |

## Required workflow before you say "done"

```bash
.guardrails/scripts/guardrail.sh <terraform-dir>   # fmt, validate, tflint, secrets, checkov, trivy
# (clone: git clone --depth 1 https://github.com/CloudNinjaDev/iac-guardrails-for-ai-agents .guardrails)
terraform plan                         # read-only; summarize the diff for the human
```

Report back with:

- the `GUARDRAILS: PASS/FAIL` line
- any skipped checks and why
- resources that will be **replaced or destroyed** in the plan

## When unsure

Ask the human. A question costs seconds, while an exposed bucket or a dropped database can't be undone.
