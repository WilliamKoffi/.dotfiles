+++
id = "LRS-001"
title = "The framework's own feature comes before another crate"
system = "rust/laravel"
status = "locked"
date = 2026-12-30
conflicts = []
requires = []
+++
# LRS-001 — The framework's own feature comes before another crate

## Decision

HTTP, queries, migrations, queues, schedule, mail, notifications, authentication and tests go
through `laravel-rust`. Another crate is added only when the framework lacks the feature or cannot
meet a written requirement. A handler only extracts, calls the slice and renders.

## Why

Features of one framework share configuration, transactions and test fakes; a second library for
the same job splits all three.

## Consequences

- The framework's guide for the feature, shipped with the crate, is read before the code is written.
- The version is young: an upgrade is its own change, with the upgrade guide read first.
