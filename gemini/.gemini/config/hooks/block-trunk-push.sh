#!/bin/bash
# Antigravity (agy) global PreToolUse hook: block `git push` directly from
# main/trunk (or with an explicit refspec targeting main/trunk). Mirrors the
# global trunk-push guard in claude/.claude/settings.json.
#
# Tripwire against accidental trunk pushes, not a security boundary (GitHub
# branch rulesets enforce it server-side): does not parse `git -c k=v push` or
# `cd <other-repo> && git push` (branch check inspects `git -C` or `cwd`).
set -uo pipefail

allow() { printf '{"decision":"allow"}\n'; exit 0; }
deny() { jq -cn --arg r "$1" '{decision: "deny", reason: $r}'; exit 0; }

command -v jq >/dev/null || deny "block-trunk-push: jq missing"
INPUT=$(cat)
TOOL_NAME=$(jq -r '.toolCall.name // empty' <<<"$INPUT" 2>/dev/null) || deny "block-trunk-push: cannot parse hook input"
CMD=$(jq -r '.toolCall.args.CommandLine // empty' <<<"$INPUT" 2>/dev/null) || deny "block-trunk-push: cannot parse hook input"
CWD=$(jq -r '.cwd // empty' <<<"$INPUT" 2>/dev/null) || CWD=""

if [[ -z "$CMD" ]]; then
  [[ -n "$TOOL_NAME" && "$TOOL_NAME" != "run_command" ]] && allow
  deny "block-trunk-push: run_command payload missing toolCall.args.CommandLine"
fi

# Only inspect commands containing a git push invocation.
if ! grep -qE '(^|[;&|[:space:]])git[[:space:]]+(-C[[:space:]]+[^[:space:]]+[[:space:]]+)?push([[:space:]]|$)' <<<"$CMD"; then
  allow
fi

# Block explicit pushes targeting main or trunk regardless of current branch.
if grep -qE 'git[[:space:]]+(-C[[:space:]]+[^[:space:]]+[[:space:]]+)?push[^;&|]*([[:space:]][^[:space:]]*:(refs/heads/)?(main|trunk)([[:space:]]|$)|[[:space:]](origin[[:space:]]+)?(main|trunk)([[:space:]]|$))' <<<"$CMD"; then
  deny "BLOCK: Refusing to push directly to main/trunk. Push a feature branch and open a PR instead."
fi

# Also check current branch of the target repo (git -C <dir> if specified, else cwd).
repo_dir="${CWD:-.}"
if [[ "$CMD" =~ git[[:space:]]+-C[[:space:]]+([^[:space:]]+) ]]; then
  cand="${BASH_REMATCH[1]}"
  cand="${cand%\"}"
  cand="${cand#\"}"
  cand="${cand%\'}"
  cand="${cand#\'}"
  [[ -d "$cand" ]] && repo_dir="$cand"
fi

branch=$(git -C "$repo_dir" branch --show-current 2>/dev/null || true)
if [[ "$branch" == "main" || "$branch" == "trunk" ]]; then
  deny "BLOCK: Currently on $branch branch. Switch to a feature branch first."
fi

allow
