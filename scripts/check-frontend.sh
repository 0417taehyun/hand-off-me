#!/bin/bash
# Every frontend check except formatting, which check-repository.sh runs for the whole repository.
# CI (frontend.yml) and the agent stop hook run this same file.
set -euo pipefail
cd "$(dirname "$0")/.."
npx --no-install eslint .
npx --no-install tsc --noEmit
npx --no-install depcruise frontend/src
npx --no-install vitest run --passWithNoTests
