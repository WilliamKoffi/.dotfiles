+++
id = "LRS-004"
title = "A migration that has run is never edited"
system = "rust/laravel"
status = "locked"
date = 2026-12-30
conflicts = []
requires = []
+++
# LRS-004 — A migration that has run is never edited

## Decision

Migrations are forward only. Once a migration has run in a shared or production database, it is
neither edited nor renamed; a new migration makes the change. Before that, the original file is
edited and the local database is rebuilt with `migrate:fresh`. Losing data takes its own
migration, separate from the one that moves it.

## Why

The framework has no rollback and tracks a migration by its file name: an edited one does not run
again, and a renamed one runs twice.

## Consequences

- `migrate:fresh` never runs on a shared or production database.
