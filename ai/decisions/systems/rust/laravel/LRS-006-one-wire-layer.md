+++
id = "LRS-006"
title = "One layer encodes replies, decodes bodies and renders errors"
system = "rust/laravel"
status = "locked"
date = 2026-12-30
conflicts = []
requires = ["STK-009"]
+++
# LRS-006 — One layer encodes replies, decodes bodies and renders errors

## Decision

A handler returns a contract message in a `Reply<T>`, and reads its body through an `Input<T>`
extractor. One middleware encodes the reply from `Accept`; the extractor decodes from
`Content-Type`. One error responder turns every failure, validation included, into the contract's
error message, with a stable code and the client's encoding.

## Why

The framework answers JSON and has no protobuf response, and its validation gives texts without
codes. One shared layer keeps handlers free of headers and lets clients translate from the code.

## Consequences

- No handler reads `Accept` or builds an error body.
