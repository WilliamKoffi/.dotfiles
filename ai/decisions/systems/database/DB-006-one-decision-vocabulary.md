+++
id = "DB-006"
title = "Every answered request uses one status vocabulary"
system = "database"
status = "locked"
date = 2026-12-05
conflicts = []
requires = []
+++
# DB-006 — Every answered request uses one status vocabulary

## Decision

- A request that someone answers (an invitation, a seat request, a transfer, a merge, a
  contact request, an approval) takes its status from one set: `pending`, `accepted`,
  `declined`, `cancelled` (the author withdrew), `expired` (no answer in time). Each request
  uses only the values it needs.
- `refused`, `approved`, `rejected` and `revoked` never name such a status. `revoked_at` stays
  a column for a revoked session, link or key: that is not an answer.
- A nuance keeps the base word as its prefix (`declined_stays`).
- The column text, the contract enum value and the event or notification kind use the same
  word.

## Why

The same decision lifecycle under different words blocks shared screens, tests and helpers,
and every reader has to translate.

## Consequences

- A new status synonym for an answered request is a finding.
