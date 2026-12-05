#!/usr/bin/env bash
# PreToolUse hook on Bash (from sous: hooks/fast-gates.sh).
# Before `git commit` or `git push`, run each `fast:` command of
# .brigade/config.yaml. Exit 2 blocks the call and gives Claude the output.
# A gate whose program is not installed here (for example `swift` on a Linux
# cloud box) is skipped with a note, not a block: the gate cannot judge.
# Each `fast:` value must stay on one line: only `^\s+fast:` lines are read.
# Runs on bash 3.2 (no mapfile / declare -A). Tests: tests/fast-gates.test.sh.
set -uo pipefail
cmd=$(jq -r '.tool_input.command // ""' 2>/dev/null)
grep -Eq '(^|[;&|(`[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+(commit|push)([[:space:]]|$)' <<<"$cmd" || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null || echo "${CLAUDE_PROJECT_DIR:-.}")
cfg="$root/.brigade/config.yaml"
[ -f "$cfg" ] || exit 0
cd "$root" || exit 0
# One `fast:` line per stack; values are single-line shell commands.
gates=()
while IFS= read -r g; do
  gates[${#gates[@]}]=$g
done < <(sed -nE 's/^[[:space:]]+fast:[[:space:]]*(.+)$/\1/p' "$cfg" | sed -E 's/^"(.*)"$/\1/; s/^'"'"'(.*)'"'"'$/\1/')
[ ${#gates[@]} -gt 0 ] || exit 0
skipped=""
for g in "${gates[@]}"; do
  prog=$(awk '{print $1}' <<<"$g")
  [ "$prog" = "cd" ] && prog=$(sed -nE 's/^cd [^&;]+(&&|;)[[:space:]]*([^[:space:]]+).*/\2/p' <<<"$g")
  if [ -n "$prog" ] && ! command -v "$prog" >/dev/null 2>&1; then skipped="$skipped$g; "; continue; fi
  if ! out=$(bash -c "$g" 2>&1); then
    printf 'Fast gate failed: %s\nFix it before commit or push.\n%s\n' "$g" "$(tail -n 40 <<<"$out")" >&2
    exit 2
  fi
done
if [ -n "$skipped" ]; then
  jq -n --arg s "$skipped" '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:("Fast gates not run here (program missing): " + $s + "CI still runs them.")}}'
fi
exit 0
