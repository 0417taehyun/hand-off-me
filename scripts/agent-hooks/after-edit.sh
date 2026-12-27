#!/bin/bash
parsed=$(node -e '
let text = "";
process.stdin.on("data", (chunk) => (text += chunk)).on("end", () => {
  const hook = JSON.parse(text);
  const strings = (value) =>
    typeof value === "string" ? [value] : value && typeof value === "object" ? Object.values(value).flatMap(strings) : [];
  const tool = hook.tool_input ?? {};
  const named = [tool.file_path, tool.notebook_path].filter((path) => typeof path === "string");
  const patched = strings(tool).flatMap((body) =>
    [...body.matchAll(/^\*\*\* (?:Add File|Update File|Move to): (.+?)\s*$/gm)].map((match) => match[1]),
  );
  console.log(hook.session_id ?? "unknown");
  console.log(hook.cwd ?? "");
  for (const path of new Set([...named, ...patched])) console.log(path);
});')
session=$(sed -n 1p <<<"$parsed")
from=$(sed -n 2p <<<"$parsed")
root="${CLAUDE_PROJECT_DIR:-$(git -C "${from:-$PWD}" rev-parse --show-toplevel 2>/dev/null)}"
[ -n "$root" ] && cd "$root" || exit 0
edits="$(git rev-parse --absolute-git-dir)/agent-edits"
mkdir -p "$edits"
code=()
py=()
while IFS= read -r file; do
  [ -n "$file" ] || continue
  case "$file" in /*) ;; *) file="${from:-$root}/$file" ;; esac
  case "$file" in "$root"/*) ;; *) continue ;; esac
  [ -f "$file" ] || continue
  printf '%s\n' "$file" >> "$edits/$session"
  case "$file" in
    *.py) uv run --directory backend ruff format --quiet "$file" >/dev/null 2>&1; py+=("$file") ;;
    *) npx --no-install prettier --write --ignore-unknown --log-level warn "$file" >/dev/null 2>&1 ;;
  esac
  case "$file" in *.ts | *.tsx | *.js | *.mjs | *.cjs) code+=("$file") ;; esac
done < <(sed -n '3,$p' <<<"$parsed")
report=""
[ ${#code[@]} -gt 0 ] && { out=$(LINT_FAST=1 npx --no-install eslint --no-warn-ignored "${code[@]}" 2>&1) || report+="$out"; }
[ ${#py[@]} -gt 0 ] && { out=$(uv run --directory backend ruff check --quiet "${py[@]}" 2>&1) || report+="$out"; }
[ -z "$report" ] && exit 0
printf 'Lint found problems in the file you just edited. Fix them now.\nIf old problems are listed too, the file went over the count kept in eslint-suppressions.json: fix the one you added.\n%s\n' "$report" >&2
exit 2
