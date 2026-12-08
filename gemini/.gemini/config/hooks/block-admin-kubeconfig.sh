#!/bin/bash
# Antigravity (agy) global PreToolUse hook: block run_command calls that reach
# for admin credentials (any path ending in admin.yaml, `talosctl kubeconfig`,
# `talosctl config new`). Mirrors claude/.claude/hooks/block-admin-kubeconfig.sh.
#
# Tripwire against agent drift, not a security boundary. Fails closed when a
# run_command payload lacks toolCall.args.CommandLine.
set -uo pipefail

allow() { printf '{"decision":"allow"}\n'; exit 0; }
deny() { jq -cn --arg r "$1" '{decision: "deny", reason: $r}'; exit 0; }

command -v jq >/dev/null || deny "block-admin-kubeconfig: jq missing"
INPUT=$(cat)
TOOL_NAME=$(jq -r '.toolCall.name // empty' <<<"$INPUT" 2>/dev/null) || deny "block-admin-kubeconfig: cannot parse hook input"
CMD=$(jq -r '.toolCall.args.CommandLine // empty' <<<"$INPUT" 2>/dev/null) || deny "block-admin-kubeconfig: cannot parse hook input"

if [[ -z "$CMD" ]]; then
  [[ -n "$TOOL_NAME" && "$TOOL_NAME" != "run_command" ]] && allow
  deny "block-admin-kubeconfig: run_command payload missing toolCall.args.CommandLine"
fi

if grep -qE 'admin\.yaml|talosctl[^|;&]*[[:space:]]kubeconfig|talosctl[^|;&]*[[:space:]]config[[:space:]]+new' <<<"$CMD"; then
  deny "Blocked: admin credential access (admin kubeconfig / talosctl kubeconfig / talosctl config new) is operator-only. Surface this command for the user to run manually instead."
fi

allow
