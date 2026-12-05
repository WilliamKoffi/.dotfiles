+++
id = "DB-008"
title = "An optional concept gets its own table, not nullable columns on its parent"
system = "database"
status = "locked"
date = 2026-12-05
conflicts = []
requires = []
+++
# DB-008 — An optional concept gets its own table, not nullable columns on its parent

## Decision

- A group of columns that exists only for some rows (a guest's identity on a participation,
  the cancellation of an event, the venue of a meeting, the answers to successive versions)
  is its own table, keyed by the parent id, with one row only when the concept occurs.
- The parent keeps the columns every row needs.

## Why

Sparse nullable columns turn a table into a god table: every caller checks which kind of row
it holds, and the rules of the optional concept have no home of their own.

## Consequences

- Several nullable columns that are always set together, on a minority of rows, are a finding.
