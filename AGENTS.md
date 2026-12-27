# Working in this repository

Read [SPEC.md](SPEC.md) for what phase 1 builds and [GLOSSARY.md](GLOSSARY.md) for the words. Use those words in code, tests and docs.

## Layout

- `backend/` Python 3.14, uv. Code in `backend/src/{domain,application,adapters,entrypoints}`, tests in `backend/tests/`. Not installed as a package: tools find code through `src/`.
- `frontend/` TypeScript (React). `frontend/src/api/` holds generated files only.
- `scripts/`, `.githooks/`, `.claude/`, `.codex/` the check kit. `.github/workflows/` CI.
- `docs/decisions/` ADRs, one file per one-way decision: `NNNN-topic.md`.

## Commands

Run from the repository root.

| Command                | Checks                                                   |
| ---------------------- | -------------------------------------------------------- |
| `npm run typecheck`    | `tsc`, then pyright (strict)                             |
| `npm run architecture` | dependency-cruiser, then import-linter (layer direction) |
| `npm run lint`         | ESLint, then ruff                                        |
| `npm run format:check` | Prettier, then ruff format                               |
| `npm test`             | vitest, then pytest                                      |
| `npm run api:types`    | regenerates TypeScript types from the backend's OpenAPI  |

Run `npm run api:types` after changing any API model and commit the result.

## How work is done

- **One Linear ticket = one branch = one pull request.** Name the branch after the ticket (`WEEK-29-architecture-skeleton`) and put the ticket id in the PR title. Do not push to `main`.
- Read the ticket first: its context, work, examples, success criteria, door and order. If it conflicts with SPEC.md, stop and ask.
- Write a failing test first, see it fail, then make the smallest change that passes. Test behaviour through use cases and HTTP, not private functions.
- **One-way tickets** add an ADR in `docs/decisions/` (context, decision, options not taken and why, consequences; one page). **Two-way tickets** stay behind a feature flag or an interface.
- Feature flags (`SUBSCRIBE_OPEN`, `SENDING_ENABLED`) default to off. Only WEEK-45 turns them on.
- A ticket's qualitative criteria need a person: list them in the PR for review instead of marking them done.

## Rules the checks enforce

- Editing a file runs its formatter and linter; finishing a session runs types, boundaries and tests. Fix what they report. Do not loosen a rule, skip a test, or add `noqa`, `type: ignore`, `eslint-disable` to pass: the rules guard in CI fails and a person must approve.
- Commits run gitleaks. Never commit `.env` or any secret; add new variable names to `.env.example` with empty values.
- `domain` and `application` import no framework. Ports live in `application`; adapters implement them.

## Language

Everything in the repository is in English: code, comments, docs, commit messages, PR text. Linear tickets are in Korean.
