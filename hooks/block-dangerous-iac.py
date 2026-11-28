#!/usr/bin/env python3
"""Claude Code PreToolUse hook: stop AI agents from mutating real infrastructure.

Blocks Bash commands that apply/destroy/import infra or edit state, and asks the
agent to run the guardrails instead. Exit code 2 = block and show stderr to the agent.
"""
import json
import re
import sys

BLOCKED = [
    (r"\b(terraform|tofu|terragrunt)\b[^;&|]*\b(apply|destroy|import)\b", "apply/destroy/import"),
    (r"\b(terraform|tofu)\b[^;&|]*\bstate\s+(rm|mv|push|replace-provider)\b", "state mutation"),
    (r"\b(terraform|tofu|terragrunt)\b[^;&|]*\bforce-unlock\b", "force-unlock"),
    (r"-auto-approve\b", "-auto-approve"),
    (r"\baws\s+cloudformation\s+(deploy|delete-stack|update-stack|create-stack)\b", "CloudFormation mutation"),
    (r"\bcdk\s+(deploy|destroy)\b", "CDK deploy/destroy"),
    (r"\bpulumi\s+(up|destroy)\b", "Pulumi up/destroy"),
]

try:
    event = json.load(sys.stdin)
except json.JSONDecodeError:
    sys.exit(0)  # not our payload; never break the agent on malformed input

if event.get("tool_name") != "Bash":
    sys.exit(0)

command = (event.get("tool_input") or {}).get("command", "")
for pattern, label in BLOCKED:
    if re.search(pattern, command):
        print(
            f"Blocked by iac-guardrails ({label}). AI agents must not change live infrastructure. "
            "Run `.guardrails/scripts/guardrail.sh <dir>` and `terraform plan`, then ask the human to apply.",
            file=sys.stderr,
        )
        sys.exit(2)
sys.exit(0)
