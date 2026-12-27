#!/bin/bash
base=${1:-origin/main}
protected=(eslint.config.mjs .dependency-cruiser.cjs tsconfig.json tsconfig.build.json .prettierrc.json backend/ruff.toml backend/pyrightconfig.json backend/.importlinter .claude .codex .githooks .github scripts/check-kit-rules.mjs scripts/rules-guard.sh scripts/agent-hooks)
failed=0
if ! git diff --quiet "$base" -- "${protected[@]}"; then
  echo "Rule files changed. A person must approve this:"
  git diff --stat "$base" -- "${protected[@]}"
  failed=1
fi
count_suppressions() {
  node -e 'let text = ""; process.stdin.on("data", (chunk) => (text += chunk)).on("end", () => { const counts = JSON.parse(text || "{}"); console.log(Object.values(counts).flatMap(Object.values).reduce((sum, rule) => sum + rule.count, 0)); });'
}
before=$(git show "$base:eslint-suppressions.json" 2>/dev/null | count_suppressions)
after=0
[ -f eslint-suppressions.json ] && after=$(count_suppressions < eslint-suppressions.json)
if [ "${after:-0}" -gt "${before:-0}" ]; then
  echo "Suppressed lint problems went up from ${before:-0} to $after."
  failed=1
fi
deleted=$(git diff --diff-filter=D --name-only "$base" -- '*.test.*' 'tests/*' 'backend/tests/*')
if [ -n "$deleted" ]; then
  echo "Tests deleted: $deleted"
  failed=1
fi
disabled=$(git diff -U0 "$base" -- '*.test.*' 'tests/*' 'backend/tests/*' | grep -E '^\+.*(\.skip\(|\.todo\(|\.only\(|\{ *skip:|\{ *todo:|@ts-|eslint-disable|pytest\.mark\.(skip|xfail)|noqa|type: *ignore|pyright: *ignore)')
if [ -n "$disabled" ]; then
  echo "Tests turned off: $disabled"
  failed=1
fi
silenced=$(git diff -U0 "$base" -- 'backend/*.py' | grep -E '^\+.*(# *noqa|type: *ignore|pyright: *ignore)')
if [ -n "$silenced" ]; then
  echo "Python checks turned off: $silenced"
  failed=1
fi
exit $failed
