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
code=$(printf '%s\n' "$changed" | grep -E '\.(ts|tsx|js|mjs|cjs)$')
failures=""
run() {
  output=$("$@" 2>&1) || failures+=$'\n'"## $*"$'\n'"$(printf '%s' "$output" | tail -40)"
}
run npm run --if-present typecheck
run npm run --if-present architecture
[ -n "$code" ] && run npx --no-install eslint --no-warn-ignored $code
python=$(printf '%s\n' "$changed" | grep -E '\.py$')
[ -n "$python" ] && run uv run --directory backend ruff check $python
run npm test --if-present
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
