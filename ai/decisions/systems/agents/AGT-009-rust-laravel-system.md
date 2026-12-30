+++
id = "AGT-009"
title = "Rust gains a Laravel framework folder"
system = "agents"
status = "locked"
date = 2026-12-30
conflicts = []
requires = []
+++
# AGT-009 — Rust gains a Laravel framework folder

## Decision

The closed list of systems gains `rust/laravel` (prefix `LRS`, applications built on the
`laravel-rust` framework).

## Why

The framework brings its own routing, queries, migrations and tests. Its conventions do not hold
on `rust/axum`, `rust/sqlx` or `rust/sea-query` used directly, and a decision tied to one
framework belongs in that framework's folder (rule 7).

## Consequences

- Its decisions are offered only to projects that choose `rust/laravel`.
- `LRV` stays the prefix of the PHP framework; `LRS` is the Rust one.
