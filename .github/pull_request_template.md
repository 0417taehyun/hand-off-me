<!--
Title: [WEEK-NN] Short summary          e.g. [WEEK-38] Add CreateShortLink port
Stacked: [WEEK-NN 1/3] Short summary    1 interface · 2 implementation · 3 tests & evidence
Write everything in English. Delete sections that do not apply and say why in one line.
-->

## Ticket

WEEK-NN: <!-- Linear link -->

## Context

<!-- Why this change exists: the problem, what the ticket asks, and what this PR covers of it. Two to five sentences. -->

## Changes

<!-- One line per behaviour, not per file. -->

-

## Door

<!-- Door = the cost of undoing this change. Keep one. -->

- **One-way**: <!-- what becomes expensive to undo --> · ADR: `docs/decisions/NNNN-topic.md`
- **Two-way**: undone by <!-- turning off FLAG_NAME / swapping the adapter behind PortName / reverting this PR -->

## Stack

<!-- Not stacked? Write "Not stacked." and delete the rest. -->

| #   | PR  | Part                                                   | State |
| --- | --- | ------------------------------------------------------ | ----- |
| 1   | #   | Interface: ports, types, API shape, shape tests        | open  |
| 2   | #   | Implementation: code and its unit tests (test first)   | draft |
| 3   | #   | Tests and evidence: integration, E2E, benchmark, shots | to do |

**Review next**: <!-- what the next PR in the stack must cover, and anything this PR leaves open on purpose -->

## Evidence

### Quantitative

<!-- Every quantitative success criterion of the ticket, with the number you measured. -->

| Criterion (from the ticket) | Target | Result | How measured |
| --------------------------- | ------ | ------ | ------------ |
|                             |        |        |              |

### Qualitative

<!-- UI or email changes: screenshots or mockups, before and after, mobile and desktop. Drag images here, or link the ones attached to the Linear ticket. -->

| Before | After |
| ------ | ----- |
|        |       |

## How to verify

```sh
npm run typecheck && npm run architecture && npm run lint && npm test
```

<!-- Add the steps a reviewer runs to see the change: a request, a page, a test name. -->

## Merge when

- [ ] CI is green: `Checks`, and `Rules guard` passes or a person approves the rule change
- [ ] Every quantitative criterion above meets its target
- [ ] A person has checked every qualitative criterion (reviewer ticks this, not the author)
- [ ] One-way: the ADR is in this PR or already on `main`
- [ ] Stacked: the PR below this one is merged and this branch is rebased on `main`
- [ ] Feature flags still default to off
- [ ] API models changed: `npm run api:types` output is committed
