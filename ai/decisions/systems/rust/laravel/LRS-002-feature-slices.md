+++
id = "LRS-002"
title = "Slices live in `src/features/`; migrations stay in one folder"
system = "rust/laravel"
status = "locked"
date = 2026-12-30
conflicts = []
requires = ["STK-004"]
+++
# LRS-002 — Slices live in `src/features/`; migrations stay in one folder

## Decision

A feature is one folder, `src/features/<slice>/`, holding its routes, models, jobs, policies and
notifications. Its `mod.rs` composes the slice and holds no logic. Code used by several slices
lives in `src/shared/`. `src/routes.rs` composes the slice routes, and `src/app.rs` configures the
application. Migrations stay directly in `database/migrations/`, and each file name carries its
slice after the timestamp.

## Why

The framework's default layout sorts code by kind and spreads one feature over many folders. It
finds jobs, listeners and commands by attribute in any declared module, so a feature folder works.
The `migrations!` macro reads one folder and skips its subfolders.

## Consequences

- A file with no `mod` line is not compiled and gives no warning: declaring it is part of adding it.
- A slice calls another through what its `mod.rs` exposes, never through its inner modules.
