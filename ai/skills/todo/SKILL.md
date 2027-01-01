---
name: todo
description: Create the todo.md of a project as a symlink into the central todo folder (~/lab/temp/todos), and show its progress with a percentage loader. Use when the user asks to init or add a todo.md, to add a task to it, or invokes /todo or /todo status.
argument-hint: "[init [name] [projects|clients|dominium] | add <task> | status [all]]"
---

# todo

The `todo.md` at the project root is a symlink. The real file is in the central folder:

```
~/lab/temp/todos/
├── TODO.<date>.md          # overview: one link for each detail file (newest file)
└── details/
    ├── projects/<name>.md  # default
    ├── clients/<name>.md
    └── dominium/<name>.md
```

## Commands

```bash
T=~/.claude/skills/todo/scripts/todo.sh
sh $T init [name] [kind]   # create the file, the symlink and the overview link
sh $T add "<task>"         # add one corrected task to "## TODOs"
sh $T status [all]         # percentage loader for this project, or for all files
```

No argument means `init` if `todo.md` is absent, and `status` if it is present.

## Init

1. Select the name. The default is the folder name. If a file in `details/` has a
   different name for this project, use that name (`vente` uses `vente-saas`).
2. Run `init`.
3. Replace the line below `## Overview` with a short summary of the project: 1 to 3
   sentences. Read the README or the manifest first. Do not change an existing summary.

## Add

1. Correct the spelling and the grammar of the text.
2. Write it as one task: imperative verb first, 20 words or less. Keep the language of the
   user. Keep names, paths and code. Do not add information.
3. If the text contains two or more actions, run `add` one time for each action.
4. Run `add`, then show the line that was added.

Examples:

| Input | Task in the file |
|---|---|
| `add smooth anomation on button/tabs` | `- [ ] Add smooth animation on buttons and tabs` |
| `the login page is brokn on mobil` | `- [ ] Fix the login page on mobile` |
| `faut ajouter des skeleton sur les page qui charge` | `- [ ] Ajouter des skeletons sur les pages en chargement` |

## Status

Run `status`. Show the script output without changes, in a code block. Then add a
summary of 1 to 3 sentences: what is done and what is next.

## File format

```markdown
# <Name>

## Overview
<short summary>

## TODOs
- [ ] <task>
```

## Writing rules (ASD-STE100)

Write the summary and new tasks in Simplified Technical English. Use the `ste` skill for
French text.

- One task per line. One action per task.
- Start a task with a verb in the imperative.
- Use 20 words or less.
- Use the active voice and one word for one meaning.
- Do not rewrite a task that is already in the file.

A completed task gets `[x]`. Do not delete its line (AGT-008).
