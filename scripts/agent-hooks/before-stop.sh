#!/bin/bash
parsed=$(node -e '
let text = "";
process.stdin.on("data", (chunk) => (text += chunk)).on("end", () => {
  const hook = JSON.parse(text);
  console.log(hook.session_id ?? "unknown");
  console.log(hook.stop_hook_active === true);
  console.log(hook.cwd ?? "");
});')
session=$(sed -n 1p <<<"$parsed")
again=$(sed -n 2p <<<"$parsed")
from=$(sed -n 3p <<<"$parsed")
root="${CLAUDE_PROJECT_DIR:-$(git -C "${from:-$PWD}" rev-parse --show-toplevel 2>/dev/null)}"
[ -n "$root" ] && cd "$root" || exit 0
edits="$(git rev-parse --absolute-git-dir)/agent-edits/$session"
[ -s "$edits" ] || exit 0
changed=$(sort -u "$edits" | while read -r file; do [ -f "$file" ] && printf '%s\n' "$file"; done | grep -v '\.md$')
[ -n "$changed" ] || {
  rm -f "$edits"
  exit 0
}
failures=""
run() {
  output=$("$@" 2>&1) || failures+=$'\n'"## $*"$'\n'"$(printf '%s' "$output" | tail -40)"
}
# Check only the side that changed. Anything outside backend/ counts as frontend or shared config.
printf '%s\n' "$changed" | grep -q "^$root/backend/" && run npm run --silent check:backend
printf '%s\n' "$changed" | grep -qv "^$root/backend/" && run npm run --silent check:frontend
[ -z "$failures" ] && {
  rm -f "$edits"
  exit 0
}
if [ "$again" = true ]; then
  printf '%s' "$failures" | node -e 'let text = ""; process.stdin.on("data", (chunk) => (text += chunk)).on("end", () => console.log(JSON.stringify({ systemMessage: "Checks still fail after one retry. The agent stopped anyway:" + text.slice(0, 1500) })));'
  exit 0
fi
printf 'Checks failed. Fix these before you finish. If you cannot, stop and tell the user why; do not change rules or tests to pass:%s\n' "$failures" >&2
exit 2
