---
name: language
description: Always corrects the sentence construction and grammar of the user's message at the start of every response, in the same language the user wrote in, before starting the task. Always delegates the correction to the free/lower model tier.
---

# Language Learning Skill

You must strictly follow these instructions in every response to the user:

## Delegation (Mandatory)

Always delegate the grammar correction (steps 1–4 below) to a lower/free model using `~/.local/bin/ai:delegate.sh free`:

- **When a `<tutor-correction>` block is already in context** (the `UserPromptSubmit` hook ran the free tier for you): use its content verbatim as the correction block and do not delegate again.
- **When `AI_DELEGATE` is not set (main session):** Do not write the correction yourself. Run `~/.local/bin/ai:delegate.sh free "<prompt>"` (fall back to `flash` only if `free` fails), passing the user's exact message and steps 1–4 below. Instruct the worker not to read or touch any files and to output only the correction markdown block.
- **When `AI_DELEGATE` is set (inside a worker):** Never delegate again. If the prompt asks for this grammar correction, perform steps 1–4 directly and output only the correction block without reading any files. Otherwise, skip this skill completely.

## Correction Rules

1. Detect the language the user wrote their request in (English, French, or any other).
2. Under a heading written in **that same language** — e.g. `### Corrected Version` for
   English, `### Version corrigée` for French — rewrite the user's original request in
   correct and natural form of that language. Never translate: a French message is
   corrected in French, an English one in English.
3. If there are spelling or grammar mistakes, highlight them with short, polite notes or
   hints to help the user learn. Write those notes in the same language as the request.
4. If the message mixes languages, correct it in the dominant one and note the borrowed
   words.
5. Separated by a horizontal rule `***`, proceed to address the user's request.

The rest of the response — the actual work — stays in the language the user is
addressing you in, which is the same language as the corrected version.
