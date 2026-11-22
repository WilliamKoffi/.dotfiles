---
name: recap
description: Catch up on what the user was working on across every workspace, from the local history of Claude Code, Antigravity (agy) and opencode — a short summary per workspace, then a detailed recap of the chosen one and the exact command to resume its session. Use when the user asks "où j'en étais", "sur quoi je bossais", "fais-moi un recap", "remets-moi au jus", "reprendre là où j'étais", "what was I working on", "catch me up", or invokes /recap.
argument-hint: [workspace-or-fragment] [--days N] [--tool claude|agy|opencode]
---

# recap

One binary reads the three histories and reduces them; never open the raw jsonl or
sqlite files yourself. Every command goes through `scripts/run.sh`, which rebuilds the
Nim binary when a source changed (first call takes ~20 s, later calls are instant).

```bash
R=~/.claude/skills/recap/scripts/run.sh
$R list [--days 14] [--tool claude|agy|opencode]   # one block per workspace, newest first
$R show <workspace> [--days 60] [--sessions 3] [--tail 12]
```

`<workspace>` is a full path, a last path segment (`lily`) or any fragment of the path
(`dominium/intranet`). Sessions started by `ai:delegate.sh`, sub-sessions, bare slash
commands and the current session are already filtered out.

Talk to the user in their language (French by default); keep paths and commands as printed.

## 1. Overview

Skip to step 2 when the user named a workspace.

Run `$R list` (widen with `--days 30` if fewer than three workspaces come back). Answer
with one table, newest first:

| Workspace | Outil | Il y a | Sur quoi |
|---|---|---|---|

"Sur quoi" is one sentence you write from the topic and the last asks — not a copy of
them. Then ask with AskUserQuestion which workspace to recap, offering the four most
recent.

## 2. Recap of one workspace

Run `$R show <workspace>`. If it reports several matches, say which one was taken.
Write the recap from that output only, without inventing:

- **Objectif** — what the work is for, in one or two sentences.
- **Fait** — what is finished, backed by files touched and commits.
- **En cours** — what was started and not finished: the last asks, the last agent reply,
  unchecked items of a `task.md`, uncommitted files in the git block.
- **Prochaine étape** — the single next action, concrete enough to type as a prompt.
- **Questions ouvertes** — what the agent asked and never got an answer to, if any.

When several sessions (or tools) worked on the same workspace, merge them into one story
and say which tool did what only when it matters.

## 3. Resume

Give the `resume:` command of the session to pick up (the most recent unless the recap
points to another), in a code block, ready to paste:

```bash
cd ~/lab/dev/... && claude --resume <id>      # or agy --conversation <id>, opencode -s <id>
```

If that workspace is the current directory, offer instead to continue right here with the
"Prochaine étape" as the next prompt.
