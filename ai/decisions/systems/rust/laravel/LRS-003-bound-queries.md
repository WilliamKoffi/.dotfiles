+++
id = "LRS-003"
title = "Queries bind their values, and a test runs each one"
system = "rust/laravel"
status = "locked"
date = 2026-12-30
conflicts = []
requires = []
+++
# LRS-003 — Queries bind their values, and a test runs each one

## Decision

A query is written with a model, the query builder or `db::query!`. Values are captured by the
macro or passed to the builder. SQL text is never built from strings; `AssertSqlSafe` is not used.
Every query is run by at least one database test. Writes that belong together run inside
`db::transaction`.

## Why

A bound value cannot inject SQL. The macro does not check the SQL against the schema when it
compiles, so a wrong column is only found when the query runs.

## Consequences

- A renamed column breaks a test, not the build: a query without a test is a finding.
