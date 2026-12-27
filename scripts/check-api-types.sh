#!/bin/bash
# Fails when frontend/src/api no longer matches the backend's OpenAPI document.
set -euo pipefail
cd "$(dirname "$0")/.."
npm run --silent api:types
git diff --exit-code -- frontend/src/api || {
  echo "frontend/src/api is stale: run npm run api:types and commit the result." >&2
  exit 1
}
