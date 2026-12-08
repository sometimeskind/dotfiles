#!/bin/bash
# Antigravity (agy) global PreToolUse hook adapter for
# claude/.claude/hooks/block-admin-kubeconfig.sh.
#
# Translates agy's camelCase run_command payload into the canonical hook's
# stdin format and exit 2 + stderr into agy's JSON decision format, so there is
# one regex and one policy. Tripwire against agent drift, not a security
# boundary; fails closed when run_command lacks toolCall.args.CommandLine.
set -uo pipefail

SCRIPT_PATH=$(readlink -f "$0")
REPO_ROOT=$(cd "$(dirname "$SCRIPT_PATH")/../../../.." && pwd)
CANONICAL="${ADMIN_KUBECONFIG_HOOK:-$REPO_ROOT/claude/.claude/hooks/block-admin-kubeconfig.sh}"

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

[[ -x "$CANONICAL" ]] || deny "block-admin-kubeconfig: canonical hook missing at $CANONICAL"

ERR=$(jq -cn --arg c "$CMD" '{tool_input: {command: $c}}' | "$CANONICAL" 2>&1 >/dev/null)
RC=$?
if ((RC == 0)); then
  allow
fi
deny "${ERR:-Blocked by block-admin-kubeconfig}"
