# hand-off.me: Phase 1 spec

A weekly letter where the publisher shares what they learned, on AI or any other subject. Each letter is published on the web first, then announced by email. Words follow [GLOSSARY.md](GLOSSARY.md).

The first letter is "How Regular Expression works?". It links the articles the publisher read through short links.

## Scope

Phase 1 does eight things and nothing else:

| #   | What                   | Notes                                                                                        |
| --- | ---------------------- | -------------------------------------------------------------------------------------------- |
| 1   | Writing                | A local editor (Milkdown). The publisher pushes the manuscript to GitHub by hand.            |
| 2   | Admin login            | GitHub OAuth. Only the GitHub user id in `ADMIN_GITHUB_ID` gets in.                          |
| 3   | Publish                | Both editions (ko, en) of a letter go on the web. No email is sent.                          |
| 4   | Letter page            | `/letters/<slug>?lang=ko\|en`, served through the CDN.                                       |
| 5   | Subscribe              | Double opt-in. Unsubscribing erases the email address.                                       |
| 6   | Send                   | The publisher presses "send"; `sender.py` sends each subscriber one email through SES.       |
| 7   | Reading log            | One row per browser the first time it opens a letter. No subscriber id.                      |
| 8   | Short links and clicks | Made by hand in the admin for each article. Each click leaves one anonymous row, then a 302. |

Not in phase 1: collecting and picking content (crawler, LLM judging), `letter_content`, A/B tests (only variant `A` until 100 subscribers), Slack, editing on the deployed admin, block-level reading logs.

## Architecture

- **Programs**: `web.py` (pages, admin, API, `/r/`) and `sender.py` (works through the delivery queue). One Postgres. Railway hosts all three, with the Railway CDN in front of `web.py`.
- **Layers** (`backend/src/`): `entrypoints → adapters → application → domain`. Imports only point inward; `lint-imports` enforces it. `domain` and `application` import no framework (FastAPI, Pydantic, SQLAlchemy, boto3).
- **Ports** (in `application`): `Channel` (send email; SES adapter), `LetterSource` (read a manuscript at a commit; GitHub adapter), and repositories. Tests use fakes.
- **Use cases**: PublishLetter, RepublishLetter, Subscribe, ConfirmSubscription, Unsubscribe, PrepareSending, SendWaiting, RecordReading, CreateShortLink, FollowLink.
- **Request facts**: one FastAPI dependency extracts bot flag, device, source and the daily visitor hash. `/r/` and `/api/reads` share it. There is no global logging middleware: CDN hits never reach the server, and `/r/` always does.
- **Feature flags** (environment variables, default off): `SUBSCRIBE_OPEN` opens the subscribe form; `SENDING_ENABLED` lets `sender.py` send to real subscribers. While off, sending goes to an allow list only.
- **Confirmation emails** go straight from `web.py` to SES, not through the queue.

## Data

The schema has eight tables. SQL migrations are the source of truth; SQLAlchemy definitions follow them by hand and CI runs `alembic check`.

| Table         | One row is                                              | Key rules                                                                                               |
| ------------- | ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| `letter`      | one weekly letter                                       | `number` PK; `slug` unique, set at first publish, never changed                                         |
| `edition`     | one language edition of a letter                        | PK (`letter_number`, `language`); republishing overwrites the row                                       |
| `subscriber`  | one subscriber                                          | email erased on unsubscribe                                                                             |
| `message`     | the email for one letter × channel × language × variant | stored once, shared by every delivery                                                                   |
| `delivery`    | one email to one subscriber                             | PK (`letter_number`, `subscriber_id`, `channel`): one per person                                        |
| `letter_read` | one browser opening a letter for the first time         | `source`, `variant` from utm; no subscriber id                                                          |
| `short_link`  | one short link                                          | `code`: exactly 4 random chars `[A-Za-z0-9_-]`, first and last alphanumeric; `target_url` http or https |
| `link_click`  | one click on a short link                               | `daily_visitor_hash`: hash of (daily secret, IP, user agent), 16 hex; no raw IP or user agent           |

Value lists are Postgres domains (enum-like): `language_code` (`en`, `ko`), `source_code` (`web`, `email`, `x`, `linkedin`, `threads`), `variant_code` (`A`, `B`).

The database cannot stop a slug change after publishing; the domain rule does, and a test covers it.

## Addresses

| Path                      | Behavior                                                                                     |
| ------------------------- | -------------------------------------------------------------------------------------------- |
| `/letters/<slug>?lang=ko` | `Cache-Control: public, s-maxage=60, stale-while-revalidate=2592000, stale-if-error=2592000` |
| `/letters/<slug>`         | 302 to `?lang=` from `Accept-Language`, `no-store`                                           |
| `/r/<code>`               | records a click, 302 to the target, `no-store`; unknown code 404                             |
| `POST /api/reads`         | records a reading, `no-store`; sent once per browser with `sendBeacon`                       |
| `/admin/*`                | admin only                                                                                   |
| `/health`                 | 200 `{"status": "ok"}`                                                                       |

The letter page removes utm parameters from the address bar after reading them, so a copied link does not count as email.

## Sending

- `PrepareSending` creates one `message` per language and one `delivery` row per confirmed subscriber. Pressing "send" twice adds no rows.
- `sender.py` picks rows with `FOR UPDATE SKIP LOCKED` and marks a row as sending **before** calling SES. A crash can leave a person without the email, never with two. People left without it are shown to the publisher.

## Types across languages

- Database → Python: SQL migration is the source; SQLAlchemy follows; `alembic check` in CI.
- Python → TypeScript: Pydantic models are the source; `npm run api:types` turns the OpenAPI document into `frontend/src/api/schema.d.ts`; CI fails if the generated file is stale.
- Value lists in Python are `StrEnum`s; a test checks them against the database domains.

## Work plan

Status lives in Linear (project "Hand-off Me", team `WEEK`). This table only records the order: a ticket can start when the tickets in "After" are done. Tickets with nothing in common can run in parallel.

Door means the cost of undoing the work. **One-way** tickets (architecture, schema parts that hold real data, anything that leaves our hands) need an ADR in `docs/decisions/`. **Two-way** tickets sit behind a feature flag or implement an interface.

| Milestone     | Ticket  | Work                                                   | Door    | After                              |
| ------------- | ------- | ------------------------------------------------------ | ------- | ---------------------------------- |
| 1. Foundation | WEEK-29 | Architecture skeleton: layers and ports                | one-way | —                                  |
|               | WEEK-30 | First migration: the eight tables                      | one-way | —                                  |
|               | WEEK-31 | Railway: web, sender, Postgres, environment            | one-way | —                                  |
|               | WEEK-32 | Email domain: SES, SPF, DKIM, DMARC, production access | one-way | —                                  |
|               | WEEK-33 | Legal check: privacy notice, visitor hash, storage     | one-way | —                                  |
| 2. Publish    | WEEK-46 | UI mockups: letter page, subscribe form, email         | two-way | —                                  |
|               | WEEK-34 | Local editor                                           | two-way | —                                  |
|               | WEEK-35 | Publish and republish                                  | two-way | 29, 30                             |
|               | WEEK-36 | Admin GitHub login                                     | two-way | 29                                 |
|               | WEEK-39 | Letter page, language redirect, CDN headers            | two-way | 35, 46                             |
|               | WEEK-40 | Admin publish screen                                   | two-way | 35, 36                             |
| 3. Send       | WEEK-37 | Subscribe, confirm, unsubscribe (`SUBSCRIBE_OPEN`)     | two-way | 29, 30, 46                         |
|               | WEEK-41 | Email body HTML                                        | two-way | 35, 46                             |
|               | WEEK-42 | Sending and `sender.py` (`SENDING_ENABLED`)            | two-way | 32, 37, 41                         |
| 4. Stats      | WEEK-38 | Short links and clicks                                 | two-way | 29, 30                             |
|               | WEEK-43 | Reading log                                            | two-way | 39                                 |
|               | WEEK-44 | Admin stats: per letter, per link                      | two-way | 36, 38, 43                         |
| 5. First send | WEEK-45 | Rehearsal, then the first real send (flags on)         | one-way | 31, 32, 33, 34, 39, 40, 42, 43, 44 |

Start WEEK-32 first: SES production access waits on AWS.
