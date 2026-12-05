+++
id = "DB-007"
title = "Per-account state lives in a member table, never in role-prefixed columns"
system = "database"
status = "locked"
date = 2026-12-05
conflicts = []
requires = ["DB-005"]
+++
# DB-007 — Per-account state lives in a member table, never in role-prefixed columns

## Decision

- When several accounts hold the same thing (a conversation, a shared object), what each
  account has of it (its role, what it hid, read or muted) is one row per account in a member
  table: `(<parent>_id, account_id)` primary key, `role`, then one column per state.
- The parent keeps only its own lifecycle. It holds no `<role>_id` or `<role>_<state>` columns
  (`initiator_hidden_at`, `recipient_hidden_at`).
- One holder per role is a unique constraint on `(<parent>_id, role)`, deferred when roles can
  swap in one change.

## Why

Role-prefixed columns force an "is this account the initiator?" branch into every query and
double with each new per-account state; a member row answers with one lookup on the account.

## Consequences

- A column named after a role plus a state is a finding: it is a member row asking to exist.
- Uniqueness of a pair, when needed, is a separate key on the parent (the two ids, sorted).
