+++
id = "LRS-005"
title = "Tests use `#[laravel::test]` and live outside the source"
system = "rust/laravel"
status = "locked"
date = 2026-12-30
conflicts = []
requires = []
+++
# LRS-005 — Tests use `#[laravel::test]` and live outside the source

## Decision

- A test that needs the application is `#[laravel::test]`, with `refresh_database` on the engine
  used in production. Integration tests are one target per slice, `tests/<slice>/main.rs`.
- The unit tests of `src/<path>.rs` live in `tests/unit/<path>.rs`. The source file attaches them
  with `#[cfg(test)] #[path = "…"] mod tests;`, so they reach private items through `super`.
  `tests/unit/` has no `main.rs`.
- External services are replaced by the framework's fakes.

## Why

Each test gets its own copy of the database and rolls back, so tests run in parallel. Source files
hold code only, and nothing becomes `pub` for a test.

## Consequences

- Tables are created in migrations, never in a test.
- A test asserts the ids the application returns, never a fixed auto-increment id.
