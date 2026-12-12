---
name: joinery
description: Recommends the right fix for one structural problem — duplication, a repeated switch, correlated primitives, a god service, scattered queries, a missing value object or DTO — starting with the simplest fix and adding a design pattern only when that falls short. Filters every option through the grain doctrine and names the wave that applies it. Read-only. Use when the user asks which design pattern fits, how to remove duplication, whether to use a value object, DTO, strategy, adapter, factory or similar, or how to fix a grain finding.
argument-hint: "<F-id | path[:symbol] | description>"
disable-model-invocation: false
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(jq *), Bash(git ls-files *), Bash(grep *)
---

# grain:joinery

Not a wave. A non-wave skill (`convention.md` §8b). In joinery, you choose the
joint that fits the two pieces, not the most complex one. Same here: one
problem in, one recommendation out.

Doctrine it reads, never restates: `convention.md` §1 (affordances), §2.1
(one-word names), §3.2 (split by role), §8 (wave order), §9.1; the family
rulebook `shared/rules/<family>.md`; `shared/shelf.md` for data access; the
project's `docs/decisions/` when it exists.

## Non-negotiables

- **Read-only.** No `Write`, no `Edit`. It changes no code and no ledger.
- **Option 0 is always "no pattern".** Delete, inline, one function, one
  parameter. A pattern comes only when option 0 cannot hold, and the report
  says why it cannot.
- **Doctrine filters patterns, not the reverse.** A pattern whose usual shape
  breaks §1 is given in its grain shape: a Strategy is a function or an enum,
  never a `PricingStrategyManager` (§1.1); behavior goes on the object holding
  the state (§1.2); a missing concept is a noun, not a service (§1.3); no state
  → a namespace (§1.4).
- **A project decision beats the table.** When `docs/decisions/` holds a
  decision on the point (for example a gateway behind one interface, validated
  newtypes, traits only when shared), follow it and cite its id.

## Procedure

1. **Read the problem.**
   - `F-NNN` → find it with `jq` in `trash/grain/roots/*/waves/*.json`. Read its
     `note`, `kind`, `path`, then read the code at `path`.
   - `path[:symbol]` → read the file, then the symbol and its callers (`grep -w`).
   - A description → find the code it names. Ask one question only if no code
     can be found.
   Read every site involved in full. A duplication is two sites or more: read
   them all.
2. **Name the symptom** with the table below. Several symptoms → take the one
   that causes the others, and list the rest in one line.
3. **Build the options**, from the bottom of the ladder: option 0 first, then at
   most two patterns from the table.
4. **Filter** each option through the non-negotiables. Drop an option that a
   project decision or the rulebook forbids, and say which one.
5. **Pick one.** The lowest option that solves the problem at every site read
   in step 1.

## Symptom table

| Symptom | Fix first | Pattern if needed | Wave |
|---|---|---|---|
| Same code in several places, one detail differs | one function with a parameter | Strategy as a function argument | split |
| Same `switch`/`match` on a type in several places | enum with methods | polymorphism | domain / affordance |
| Three or more correlated primitives in signatures | — | Value Object | domain |
| Data crossing a boundary (HTTP, queue, file) | — | DTO | domain |
| Repeated string or number literals | — | enum / union | literal / domain |
| Method acts more on another object than on its own | move the method | — | affordance |
| Large service or controller | extract the domain noun | — | affordance / split |
| Behavior chosen by several booleans | one enum of states | State | domain |
| External API called from many places | one interface | Adapter | boundary |
| Queries scattered across callers | — | Repository (shelf) | shelved |
| Same validation repeated | a validated type | Value Object | domain |
| Logging, cache or authorization around calls | the framework's middleware | Decorator | boundary |
| Creation that varies by type | one `match` | Factory, only with two products or more | domain |
| Several parts react to one change | a direct call | Observer / framework events | affordance |
| Action to replay, undo or queue | — | Command | domain |

A problem outside the table: apply the same ladder, and say that the table had
no row for it.

## Output

Write the report in French controlled language, `convention.md` §9.1.

```
Problème
  Le calcul du total est écrit 3 fois : Cart.php:40, Order.php:88, Invoice.php:21.
  Seul le taux de taxe change.

Options
  | # | Option                              | Ce qui change          | Coût   | Risque |
  | 0 | Une fonction total(lines, rate)     | 3 sites → 1 appel      | faible | faible |
  | 1 | Value Object Money avec total()     | nouveau type, 3 sites  | moyen  | faible |
  | 2 | Strategy pour la taxe               | 1 type par taux        | élevé  | moyen  |

Recommandation
  Option 0. Seul un nombre change. Une fonction suffit.
  L'option 1 devient utile si le montant circule entre plusieurs modules.

Application
  Wave split. Commande : /grain:split app/
  Décisions suivies : MNY-001.
```
