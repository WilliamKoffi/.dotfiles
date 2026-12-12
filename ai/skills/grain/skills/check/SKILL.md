---
name: check
description: Verifies that the grain ledger still matches the code. For every undecided finding and plan entry, tests that its file and symbol still exist and reports each as valid, moved, gone or symbol-missing. Then runs survey in top-up mode to find new findings. Writes nothing itself. Use after a wave that changed code, when the user asks whether the ledger is still true, or wants to look for new findings.
argument-hint: "[root]"
disable-model-invocation: false
user-invocable: true
allowed-tools: Read, Glob, Grep, Skill, Bash(jq *), Bash(git ls-files *), Bash(git status *), Bash(test *), Bash(grep *)
---

# grain:check

Not a wave. A non-wave skill (`convention.md` §8b). It answers two questions
per root: **is the ledger still true**, and **is there something new**.

Doctrine it reads, never restates: `convention.md` §7.2 (finding shape), §7.3
(`plan.json`, `from[]`), §7.6 (re-anchoring), §8b, §9.1;
`skills/survey/SKILL.md` "Top-up"; `skills/status/SKILL.md` §1 and §3.

## Non-negotiables

- **Writes nothing itself.** No `Write`, no `Edit` in the grant. It never sets
  `stale`, never rewrites a `path`, never closes a finding. Re-anchoring is the
  duty of the wave that moved the path (§7.6); `check` names that wave.
- **Never decides.** A verdict is a fact about the disk, not a judgment on the
  finding. A valid path does not mean the problem is still there.
- **`survey` writes the new findings.** The top-up is the only write this skill
  causes, and `survey` is its author.

## Procedure

Work from the repository root. `$1`, when given, limits the run to one root.

### 1. Preflight

Same as `status` §1: `capability.json` absent → next command `/grain:doctor`,
stop. A root with no `ledger.json` → next command `/grain:survey <path>`, stop
for that root.

### 2. Verify

For every finding with `status` in `open`, `deferred`, `blocked`. Skip `closed`
and `exempt`: they are already decided.

```sh
d=trash/grain/roots/<root>
jq -r '.wave as $w | .findings[]
       | select(.status=="open" or .status=="deferred" or .status=="blocked")
       | [.id, $w, .path, (.symbol // ""), (.stale // false)] | @tsv' "$d"/waves/*.json
```

Verdict per finding, first match wins:

| Test | Verdict |
|---|---|
| `stale` already `true` | **déjà stale** — a wave marked it |
| `test -e <path>` fails, and `git ls-files` finds exactly one file with the same basename | **déplacé** — give the new path |
| `test -e <path>` fails otherwise | **disparu** |
| `symbol` set, and `grep -qw <symbol> <path>` fails | **symbole absent** |
| else | **valide** |

Then the same tests on every `plan.json` entry, once per `from[]` item
(`path` or `path@symbol`). An entry with one failing item is reported once,
with that item.

### 3. Report the verification

Per root, a table of the findings that are **not** valid: `id`, `wave`, `path`,
verdict, new path when moved. Then the counts: valid, moved, gone, symbol
missing, already stale.

For each moved or gone path, say which wave should have re-anchored it (§7.6)
— the last closed wave among `slice`, `split`, `drift` whose shard lists that
path in `touched[]` or `created[]`, else "inconnue". Give the action in one
line. Never apply it.

All valid → say so in one sentence.

### 4. Look for new findings

1. `git status --porcelain` not empty → stop before the top-up. Print the
   commit command. A top-up on a dirty tree surveys code that is not saved.
2. Else, for each entry of `ledger.scopes[]`, invoke the Skill `grain:survey`
   with the argument `top-up <scope>`.
3. Report the three numbers each top-up gives: candidates, duplicates
   filtered, findings appended. Zero appended is a good result: say so.

### 5. Next

Same logic as `status` §3. Print the command for the user to type,
`/grain:<wave> <path>`. Do not invoke a mutating wave.

## Output

Write the report in French controlled language, `convention.md` §9.1.

One block per root:

```
root api · 42 findings vérifiés

Vérification
  valides          38
  déplacés          2   F-012 app/Old.php → app/Billing/Invoice.php
                        F-019 app/Pay.php → app/Billing/Payment.php
  disparus          1   F-021 app/Legacy.php
  symbole absent    1   F-030 app/Cart.php  getTotal
  Cause : la wave split a déplacé ces fichiers sans ré-ancrage (§7.6).
  Action : corrigez le path de F-012 et F-019 dans waves/<wave>.json.
           Mettez "stale": true sur F-021 et F-030.

Nouveaux findings (survey top-up)
  app/   12 candidats · 10 doublons · 2 ajoutés

Suite
  /grain:domain app/
```
