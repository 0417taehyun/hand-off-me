#!/bin/bash
# Every backend check. CI (backend.yml) and the agent stop hook run this same file.
set -euo pipefail
cd "$(dirname "$0")/../backend"
export PYTHONPATH=src
uv run ruff format --check
uv run ruff check
uv run pyright
uv run lint-imports
uv run pytest -q
