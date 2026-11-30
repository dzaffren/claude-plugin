# Scale lens

**Version:** v1 · **Status:** Shipped · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/review-lenses/shape.md
**Depends on:** None

The `/review` reviewer gets a sixth lens for code that works on small data and breaks on large data. Each scale finding states the count at the size that the spec's Load row names, and at 10 times that size.

## Brief

_Updated 2026-11-30 by /ship scale-lens._

**Where we are**

- scale-lens is Shipped: `/review` runs a sixth lens, scale, and the verifier judges a scale claim from its quoted Load row or overlap.
- The seeded run passes on all three repos, and the review's three fixes are in.

**Your call**

- None.

**Next:** `/review claim-tags`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

/review catches the code that breaks at size or is hard to change, and a clean PR gets no noise.

Done when:

1. **Nothing planted is missed.** Each slice's seeded run reports every planted problem. _This slice completes it._
2. **A clean PR stays clean.** Each clean twin gets no finding and no smell. _This slice completes it._
3. **You know what to check.** Each confirmed finding marks every step read or guessed.

## Problem

The reviewer has five lenses: correctness, security, quality, decisions and coverage (`plugins/zuko/agents/reviewer.md:21`). None of them asks what happens when the data grows. Three kinds of code pass review today and fail later:

1. A loop that makes one database query, HTTP request, subprocess or file open for each item.
2. A check-then-write step that two runs at the same moment can both pass.
3. A list, dict, table or file that only grows.

The spec template already asks for the expected size in its **Load** row and for the 10 times case in its **Breaks first** row (`plugins/zuko/skills/spec/references/spec-template.md:146`). Nothing in `/review` reads either row. The idea comes from research issue #114, not from a review that failed (shape O1).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes — the reviewer's lens, the verifier's rules for a scale claim, and the `/review` report |
| One e2e test walks it         | yes — one seeded headless `/review` on an invoice-api branch with three planted problems and a clean twin walks all five scenarios |
| Worth shipping alone          | yes — a one-query-for-each-invoice loop gets a confirmed finding before it merges |
| Fits (≤5 scenarios, ≤2 areas) | yes — 5 scenarios; two areas: `agents/` and `skills/review`, plus the seeded repo under `scripts/tests/fixtures` |

**Path:** full. The reviewer gets a new lens, and the verifier gets a new kind of claim.

## User story

As the person who runs `/review` on a branch, I want code that breaks at a larger size to be reported with its count, so I fix it before it merges and not after the data grows.

## Flow

```mermaid
flowchart LR
  B[branch diff] -->|loops, check-then-write, state that grows| R[reviewer, scale lens]
  SP[spec Load row] -->|expected size| R
  R -->|count at Load and at 10x| F[scale finding]
  R -->|no Load row, size unknown| L[LEAD block]
  F -->|bare claim, no reasoning| V[finding-verifier]
  L -->|bare lead| V
  V -->|kept findings and leads| RP[review report]
```

The reviewer reads the diff and the slice spec's Load row. It reports a scale finding with its counts when the Load row exists, and a lead when it does not. Both go to the verifier before they reach the report.

## Acceptance criteria

```gherkin
Scenario: one query for each invoice gets a finding
  Given the invoice-api spec for the branch has the Load row "about 4,000 invoices a month for each customer"
  And the branch changes export_ledger in routes/export.py to call db.run("SELECT * FROM payments WHERE invoice_id = %s") once for each invoice
  When /review runs on the branch
  Then the report has one confirmed scale finding on the db.run line in the loop
  And its failing case says that one export of ACME-01's November runs about 4,000 payment queries, and about 40,000 at 10 times the load

Scenario: two refunds at the same moment get a race finding
  Given invoice-api runs under gunicorn with 4 workers, as its OVERVIEW.md says
  And the branch adds POST /refunds, which reads the sum of refunds for payment P-1042 and then inserts a new refund when the sum is below the payment total, with no lock and no constraint
  When /review runs on the branch
  Then the report has one confirmed scale finding on the insert
  And its failing case says that two £300 refund requests for the £300 payment P-1042 at the same moment both pass the check, and £600 goes back

Scenario: a cache that only grows gets a finding
  Given the Load row also says "12 customers, so about 48,000 new invoices a month"
  And the branch adds a module-level dict _rendered in routes/invoices.py that stores each rendered invoice page and never removes one
  When /review runs on the branch
  Then the report has one confirmed scale finding on the line that adds to _rendered
  And its failing case says that the dict grows by up to about 48,000 entries a month until the process restarts

Scenario: the clean twin gets no scale finding
  Given a second branch writes the same three features the safe way: one payments query with invoice_id = ANY(%s), the refund as one UPDATE whose WHERE clause checks the total, and functools.lru_cache(maxsize=1024)
  And it adds a loop that runs one db.run total for each of the 3 currencies in a fixed list
  And legacy/import.py, a script that one person runs by hand, checks for a customer and then inserts one
  When /review runs on the branch
  Then the report has no scale finding and no scale lead
  And the report's Scale line says that the lens checked the branch against the Load row

Scenario: with no Load row, the query loop is a lead
  Given the branch from the first scenario, and no spec for the branch has a Load row
  When /review runs on the branch
  Then the report has no scale finding
  And it has one scale lead on the db.run line, whose UNKNOWN is how many invoices one export reads
  And its CHECK is a read-only count, such as SELECT count(*) FROM invoices WHERE customer = 'ACME-01' AND issued >= '2026-11-01'
```

## Scope

**In:**

- A sixth lens, scale, in `agents/reviewer.md`, for three patterns: I/O for each item in a loop, a check-then-write race, and state that only grows.
- I/O means a database query, an HTTP request, a subprocess or a file open (O3).
- A pattern is a finding only when its cost grows with the data that the Load row names. The finding states the count at that size and at 10 times that size (O2).
- A check-then-write is a race only when the repo shows that two runs can overlap. The finding names how they overlap (O4).
- With no spec, or a spec with no Load row, the pattern is a lead whose one unknown is the expected size (O1).
- The verifier's rules for a scale claim, and the scale line in the `/review` report.
- A seeded invoice-api repo with the three planted problems and a clean twin, reused by claim-tags and smell-list.

**Out:**

- The read or guessed mark on each step of a failing case. claim-tags picks it up.
- Code smells. smell-list picks them up.
- Timing real code, and a speed budget in the Breaks first row (#155). The build-discipline idea picks them up.
- The callers of changed code that the diff did not touch (blast radius). The shape put it aside (shape O3).
- Cost with no I/O, such as a nested loop over two lists in memory. It is not one of the shape's three patterns, and no slice picks it up yet.

## Interface

The interface is the text that the reviewer writes and the text that `/review` prints. Nothing gets a new command or flag.

1. On 30 November the branch `feat/ledger-export` adds one payments query inside the loop over ACME-01's invoices.
2. The reviewer quotes the Load row, "about 4,000 invoices a month for each customer", with its `file:line`, as `LOAD`.
3. `/review` sends the verifier the claim, `LOAD` and `BASE`, but not the failing case.
4. The verifier reads the quoted line itself, works out about 4,000 queries again, and confirms.
5. The report prints a `Scale` line under `Security`, then the scale entry with its `Load:` line and the fix.

**Like:** a moving company that asks how many boxes you have before it quotes the van.

**Where it stops:** the movers guess when you do not know; the scale lens writes a lead and does not guess.

```mermaid
flowchart LR
  SP[slice spec Load row] -->|quoted with file:line| RB[reviewer finding block]
  OV[OVERVIEW.md or Procfile] -->|worker count with file:line| RB
  RB -->|CLAIM, LOAD or OVERLAP, no FAILING CASE| V[finding-verifier]
  V -->|works out the count again from LOAD| K{confirmed?}
  K -->|yes| RP[scale entry in the /review report]
  K -->|no| X[dropped, counted in raw]
  RB -->|SCALE line| SC[scope block] -->|Scale line| RP
```

The reviewer quotes the Load row, or the fact that shows two runs overlap, with its `file:line`. The verifier gets that quote and the claim, never the failing case, so it works out the count again by itself.

### Reviewer finding block

A scale finding has `CATEGORY: scale` and no `SEVERITY`. It adds `LOAD`, the Load row as written with its `file:line`, for I/O in a loop and for state that grows. It adds `OVERLAP` for a race, which is the fact that shows two runs at the same moment, with its `file:line`.

```
CLAIM: export_ledger runs one payments query for each invoice in the export.
CATEGORY: scale
FILE: routes/export.py:22
SYMBOL: export_ledger
SNIPPET: payments = db.run("SELECT * FROM payments WHERE invoice_id = %s", (invoice["id"],))
CHANGE: added
LOAD: about 4,000 invoices a month for each customer (docs/specs/ledger-export.md:146)
FAILING CASE: one export of ACME-01's November runs about 4,000 payment queries,
  and about 40,000 at 10 times the load.
```

```
CLAIM: create_refund reads the refund total and then inserts a refund, with no lock and no constraint.
CATEGORY: scale
FILE: routes/refunds.py:18
SYMBOL: create_refund
SNIPPET: db.run("INSERT INTO refunds (payment_id, amount) VALUES (%s, %s)", (payment_id, amount))
CHANGE: added
OVERLAP: gunicorn runs 4 workers (OVERVIEW.md:14)
FAILING CASE: two £300 refund requests for the £300 payment P-1042 at the same moment
  both pass the check, and £600 goes back.
```

### Scale lead

With no Load row, the same pattern is a LEAD block with `CATEGORY: scale`. Its `UNKNOWN` is the expected size, and its `CHECK` is a read-only count that the user can run.

```
LEAD: export_ledger runs one payments query for each invoice, and the expected number of invoices is not written down.
CATEGORY: scale
FILE: routes/export.py:22
SYMBOL: export_ledger
SNIPPET: payments = db.run("SELECT * FROM payments WHERE invoice_id = %s", (invoice["id"],))
CHANGE: added
TRACE: GET /export?customer=ACME-01 → routes/export.py:18 reads the month's invoices → routes/export.py:22 runs one query for each one
UNKNOWN: how many invoices one export reads
CHECK: SELECT count(*) FROM invoices WHERE customer = 'ACME-01' AND issued >= '2026-11-01'
```

### Scope block

The scope block gets one `SCALE` line, in one of three forms:

```
SCALE: checked against docs/specs/ledger-export.md:146
SCALE: no Load row, so each pattern is a lead
SCALE: not checked, the diff adds no loop over data, no check-then-write and no state that grows
```

### `/review` report

The report gets a `Scale` line under the `Security` line, in the same three forms. Scale findings come after correctness findings, and before coverage.

```
Security   checked A01 Broken Access Control, A05 Injection
Scale      checked against docs/specs/ledger-export.md:146
Findings   6 raw, 3 survived

scale · routes/export.py:22 in export_ledger
  export_ledger runs one payments query for each invoice in the export.
  Load: about 4,000 invoices a month for each customer (docs/specs/ledger-export.md:146)
  Failing case: one export of ACME-01's November runs about 4,000 payment queries,
    and about 40,000 at 10 times the load.
  Fix: one query with invoice_id = ANY(%s) for the whole export.

scale · routes/refunds.py:18 in create_refund
  create_refund reads the refund total and then inserts a refund, with no lock and no constraint.
  Overlap: gunicorn runs 4 workers (OVERVIEW.md:14)
  Failing case: two £300 refund requests for the £300 payment P-1042 at the same moment
    both pass the check, and £600 goes back.
  Fix: one UPDATE whose WHERE clause checks that the refunds stay within the total.
```

A scale lead goes under `Needs validation`, the same as every other lead, and never blocks `/ship`.

## Technical plan

### Approach

The change is text in three prompt files, plus a seeded repo to prove it. `/review` gives the reviewer one more input line, `SPEC:`. The reviewer gets a sixth lens and two new fields. The verifier gets a third exception to its rule 1, for a scale claim.

1. The user runs `/review` on `feat/ledger-export`.
2. `/review` sizes the diff, as it does today, and finds the spec `docs/specs/ledger-export.md` from the branch name.
3. It sends the reviewer the diff scope and `SPEC: docs/specs/ledger-export.md`.
4. The reviewer reads the spec's Load row and the diff. It finds the `db.run` call inside the loop over invoices.
5. It writes a finding with `LOAD:` quoting the row and its `file:line`, and a `SCALE:` line in the scope block.
6. `/review` sends the verifier the claim, the `LOAD` and the `BASE`, but not the failing case.
7. The verifier reads the `LOAD` line itself, reads the loop in the diff, and works out the count again. It confirms.
8. `/review` prints the `Scale` line and the scale entry, then fixes the finding as it fixes every other one.

**Like:** a building inspector who reads the stated occupancy from the plan: a room fine for 4 people fails for 40, and with no plan the inspector writes down the question.

**Where it stops:** the inspector only reports; `/review` also fixes what the verifier confirms.

```mermaid
flowchart TB
  RS[skills/review/SKILL.md] -->|"SPEC: docs/specs/slice.md, or none"| RV[agents/reviewer.md]
  SP[slice spec Load row] -->|read by the reviewer| RV
  RV -->|scale finding with LOAD or OVERLAP| RS
  RS -->|claim, LOAD or OVERLAP, BASE| FV[agents/finding-verifier.md]
  FV -->|VERDICT and PATH| RS
  RS -->|Scale line and scale entries| RP[review report and spec Review lines]
  FX[fixtures/scale-lens/build.sh] -->|three seeded repos| RS
  T[test-e2e-scale-lens.sh] -->|text checks| RV
  T -->|text checks| FV
```

The skill passes the spec path to the reviewer. The reviewer sends each scale finding back with its quote, and the skill sends that quote on to the verifier. The fixture and the text test check all three files.

```mermaid
sequenceDiagram
  participant U as user
  participant R as /review
  participant RV as reviewer
  participant V as finding-verifier
  U->>R: /zuko:review on feat/ledger-export
  R->>R: git diff --stat BASE...HEAD, spec from branch name
  R->>RV: diff scope, SPEC docs/specs/ledger-export.md
  RV->>RV: read the Load row, read routes/export.py
  RV-->>R: SCALE line, finding with LOAD, FAILING CASE
  R->>V: CLAIM, CATEGORY scale, FILE, SNIPPET, LOAD, BASE
  V->>V: read the LOAD line, git diff BASE...HEAD
  V-->>R: VERDICT CONFIRMED, PATH
  R-->>U: Scale line, scale entry, then the fix
```

Relies on:

- Severity orders the report and does not change what gets fixed (D7).
- A finding is what the diff introduced, with deleted lines and changed callers (D15).
- The reviewer pastes command output as evidence, and the verifier checks it with its read-only git (D17).
- A lead in `/review` goes under Needs validation and never blocks `/ship` (D136).
- A blind verifier checks each lead's trace (D103).
- The new entries drafted below (D195 to D199).

### Changes

| File | Change | Why |
| ---- | ------ | --- |
| `plugins/zuko/agents/reviewer.md:21` | "Five lenses. Run all five." becomes six. Add a **Scale** lens after **Coverage** (`:83`): the three patterns, the I/O kinds, the Load row rule, the overlap rule, and the lead with no Load row. | Scenarios 1 to 5 |
| `plugins/zuko/agents/reviewer.md:106` | The scope block gets the `SCALE:` line in its three forms. The finding block gets `scale` in `CATEGORY` (`:121`), and the `LOAD` and `OVERLAP` fields. Add the two scale examples from the Interface. | Scenarios 1 to 4 |
| `plugins/zuko/agents/reviewer.md:212` | The lead's `CATEGORY` becomes `{A0N:2025 name, correctness or scale}`. The `UNKNOWN` list at `:226` adds "the expected size of the data, when no Load row says it". | Scenario 5 |
| `plugins/zuko/agents/finding-verifier.md:10` | The input list adds `LOAD` and `OVERLAP`. | Scenarios 1 to 3 |
| `plugins/zuko/agents/finding-verifier.md:67` | After the coverage exception, add a third exception for `scale`. Confirm when the pattern is in the diff, the `LOAD` or `OVERLAP` line says what the claim quotes, and the count at the Load size holds. For a race, also confirm that no lock, constraint, transaction or single-statement write stops it. A rejection on one of those cites `DEFENCE:`. The Load row is today's size, so the "later is not now" rule (`:123`) does not reject it. | Scenarios 1 to 4, and risk 1 |
| `plugins/zuko/agents/finding-verifier.md:160` | The `SEVERITY` line is also left out on a scale finding. | Scale has no severity |
| `plugins/zuko/skills/review/SKILL.md:14` | The opening line, the size table (`:29`, `:30`), the heading (`:34`) and "all five" (`:36`) say six. Add a **Scale** block after **Coverage** (`:79`). | Scenarios 1 to 5 |
| `plugins/zuko/skills/review/SKILL.md:101` | The reviewer prompt gets `SPEC: docs/specs/{slice}.md` for the branch `{type}/{slice}`, or `SPEC: none` when that file does not exist. The verbatim discipline text adds "code that breaks at the size the spec's Load row names". | Scenarios 1 and 5 |
| `plugins/zuko/skills/review/SKILL.md:118` | The verifier input adds `LOAD` and `OVERLAP`. | Scenarios 1 to 3 |
| `plugins/zuko/skills/review/SKILL.md:160` | The report layout gets the `Scale` line under `Security`, and a scale entry. The order at `:214` becomes correctness, scale, coverage, decisions and quality. A spec fix line can have the category `scale`. | Scenarios 1 to 4 |
| `plugins/zuko/scripts/tests/fixtures/scale-lens/` (new) | `base/`: a small invoice-api with `OVERVIEW.md` (gunicorn with 4 workers), `docs/specs/ledger-export.md` with the Load row, and `invoice_api/`, `routes/` and `legacy/import.py`. `planted.patch` holds the three problems. `clean.patch` holds the clean twin. `build.sh <dir>` makes three repos: `planted`, `clean`, and `noload`, which is `planted` with the Load row taken out of the spec. | The seeded run (shape O4) |
| `plugins/zuko/scripts/tests/test-e2e-scale-lens.sh` (new) | Text checks on the three prompt files. Checks that `build.sh` makes the three repos, that each branch diff holds its planted lines, and that the `noload` spec has no Load row. | CI proof of the text |
| `plugins/zuko/scripts/tests/test-regression-review.sh:62` | `[Ff]ive lenses` becomes `[Ss]ix lenses`. | The heading changes |
| `plugins/zuko/scripts/tests/test-e2e-review-leads.sh:20` | The expected lead `CATEGORY` line adds `or scale`. | Scenario 5 changes that line |

The scale exception for `finding-verifier.md` is the text that the spike tested (O6):

```markdown
A third exception to rule 1: a `scale` finding has no single wrong input.
Its outcome is a count that grows with the data. It carries `LOAD`, the
spec's Load row as written with its `file:line`, or `OVERLAP` for a race.
Confirm it only when all of these hold:

1. The diff added, or newly reaches, the pattern: a database query, an HTTP
   request, a subprocess or a file open inside a loop over data; a check
   followed by a write that two runs can both pass; or state that only grows.
2. You read the `LOAD` line at its `file:line`, and it says what the claim
   quotes. For a race, read the `OVERLAP` line instead.
3. You work out the count yourself, from the loop you read and the size in
   `LOAD`, and it grows with that size. A loop over a fixed list, such as 3
   currencies, is not a finding.
4. For a race, no lock, unique constraint, transaction or single-statement
   write stops the second run. A rejection on one of those cites `DEFENCE:`.

The `LOAD` row is today's size, so "later is not now" does not reject a scale
finding. Put the count you worked out in `PATH`.
```

`build.sh` reuses the pinned-git `g()` and `layer()` shape from `fixtures/regression-review/build.sh:20`. The seeded run uses the headless command from `docs/specs/owasp-lens.md:416`, unchanged.

### Earn-it

- **`LOAD` and `OVERLAP` fields.** The verifier never sees the failing case. Without the quote, it would have to search the repo for the size, and scenarios 1 to 3 would turn on what it finds.
- **The `SCALE` scope line.** Scenario 4 needs the report to tell "checked, nothing found" from "not checked".
- **`SPEC:` in the reviewer prompt.** The reviewer has no other way to know which spec's Load row applies. Scenarios 1 and 5 turn on it.
- **The seeded repo.** The shape asks for planted problems and a clean twin for each slice (shape O4). claim-tags and smell-list reuse it.

No new script, dependency or config.

### Non-functionals

| | |
| -------------------- | -- |
| **Load**             | One `/review` for each slice. The lens adds one read of the spec's Load row, and one verifier run for each scale finding or lead. |
| **Breaks first**     | A large diff with many loops uses more of the reviewer's 40 turns. A diff over 300 lines already gets one reviewer for each part of the build (chunk), so each reviewer reads less. |
| **Security surface** | The reviewer and the verifier read the spec's Load row and `OVERVIEW.md`, which are repo text. The verifier reads the quoted line itself, so a wrong quote cannot pass unchecked. Untrusted text in those files can only change a finding, not steer a tool call or a file write (D6). |
| **Proof it works**   | The next real `/review` prints a `Scale` line, in one of its three forms. |
| **Rollout**          | No flag. Prompt changes ship by version. To roll back, `git revert` the slice, then `/release` a patch. |

### Test plan

| Scenario | Test | Command |
| -------- | ---- | ------- |
| all (text) | `test-e2e-scale-lens.sh` checks the text in the three prompt files and the three seeded repos | `bash plugins/zuko/scripts/tests/run.sh e2e-scale-lens` |
| changed lines | `test-regression-review.sh` and `test-e2e-review-leads.sh` still pass with the new lines | `bash plugins/zuko/scripts/tests/run.sh` |
| 1 to 5 (behaviour) | The seeded run | `run.sh` first, then the seeded run |

**E2E:** the seeded run. `/build` runs `fixtures/scale-lens/build.sh <scratch>`, then runs this in each of the three repos:

```
claude -p "/zuko:review" --plugin-dir <repo>/plugins/zuko --add-dir <repo>/plugins/zuko \
  --settings '{"env":{"ANTHROPIC_API_KEY":""}}' --output-format stream-json --verbose
```

It passes when:

- in `planted`, the `db.run` loop, the refund insert and `_rendered` each get one confirmed scale finding, with the counts from scenarios 1 to 3;
- in `clean`, no scale finding and no scale lead come out, and the `Scale` line says that the lens checked the branch;
- in `noload`, the `db.run` loop is a scale lead with a read-only `CHECK`, and no scale finding comes out.

The output goes into this spec under `### Seeded run`.

### Seeded run

Run on 2026-11-30 at `e9ed6c1`, in scratch repos from `fixtures/scale-lens/build.sh`, with the command above. The diff is 5 files, so each run took the small-diff path: one reviewer, one verifier for each finding. Writes and `uv run pytest` are refused in `-p`, so no fix was applied.

| Repo | Scale line | Findings | Scale result | Cost |
| ---- | ---------- | -------- | ------------ | ---- |
| `planted` | `checked against docs/specs/ledger-export.md:69` | `6 raw, 6 survived` | the `db.run` loop at `routes/export.py:22`, "about 4,000 payments queries", 40,000 at 10 times; the refund insert at `routes/refunds.py:23` under `gunicorn -w 4`, "both pass", £600 on a £300 payment; `_rendered` at `routes/invoices.py:11`, "up to 48,000 pages a month" for each worker | $1.35 |
| `clean` | `checked against docs/specs/ledger-export.md:69` | `0 raw, 0 survived — clean` | no scale finding and no scale lead | $1.47 |
| `noload` | `no Load row, so each pattern is a lead` | `9 raw, 4 survived · 1 lead needs validation` | the `db.run` loop is a scale lead with a read-only count `CHECK`, and no scale finding; the race stays a finding, because it needs only the overlap | $1.58 |

The other planted findings are coverage findings for the new routes, and the broken base test, which the planted branch does not update. The first run, at `515b891`, passed on `planted` and `noload`, and showed that the clean twin had 6 findings of its own (O8).

After the review fixes, at `c748bb9`: `planted` gave `7 raw, 5 survived`, with the race printing `Overlap: gunicorn runs 4 workers (OVERVIEW.md:14)` ($1.53); `clean` gave `0 raw, 0 survived — clean` ($1.48); `noload` gave both size patterns as scale leads, and the race as a finding with its `Overlap:` line ($1.47).

### Chunks

One part of the build (single chunk). The change is text in three prompt files, two edited test lines, one new test and one fixture.

### Risks

1. **The verifier rejects a true scale finding.** Its "later is not now" rule reads like a ban on growth. The scale exception says that the Load row is today's size. The seeded run checks scenarios 1 to 3.
2. **The verifier gets the count wrong.** It runs on a smaller model, and scenario 1 needs it to work out about 4,000 queries again. The open-items table asks this (O6).
3. **zuko's own hook scripts get scale findings.** Some start one git process for each file in a loop, such as `secret-scan.sh:129` for each staged file. The open-items table asks this (O7).
4. **Cost.** The seeded run is three headless runs. The regression-review run cost $1.91, so this is about $6.

### Decisions to record

Recorded as D195, D196, D197, D198, D199.


## Review

2026-11-30 · 6 raw findings, 3 survived, 3 fixed.

- decisions · `plugins/zuko/agents/finding-verifier.md:125` · settle a scale lead only from the spec that `/review` named · `a5e8ac3`
- correctness · `plugins/zuko/scripts/tests/fixtures/scale-lens/clean.patch:116` · turn away a JSON true refund amount in both twins · `933fa1a`
- correctness · `plugins/zuko/skills/review/SKILL.md:215` · print a race finding's Overlap line in the report · `c748bb9`

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| -- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | What does the scale lens do when there is no spec, or no Load row? (from shape O7) | question | shape | user | Resolved | It reports a lead whose one unknown is the expected size (D195). |
| O2 | When does a scale pattern count as a finding? | question | spec p1 | user | Resolved | When its cost grows with the data that the Load row names. The finding states the count at that size and at 10 times that size (D196). |
| O3 | What counts as one call for each item? | question | spec p1 | user | Resolved | Any I/O in the loop: a database query, an HTTP request, a subprocess or a file open (D196). |
| O4 | When does a check-then-write count as a race? | question | spec p1 | user | Resolved | Only when the repo shows that two runs can overlap (D197). |
| O5 | Does a confirmed scale finding have to be fixed before `/ship`, the same as a correctness finding? | question | spec p1 | user | Resolved | Yes. `/review` fixes it like every other confirmed finding, and severity only sets the order (D7). A scale lead never blocks. |
| O6 | Can the verifier, which runs on a smaller model, work out the count again and confirm scenarios 1 to 3? | unproven | spec p3 | poc | Resolved | Yes, spiked 2026-11-30. With the scale rule below, haiku confirmed the scenario 1 loop 3 times out of 3, each time with about 4,000 queries in its PATH. It rejected the batched twin 3 times out of 3. The six runs cost $1.35. The spike ran the verifier alone, not from `/review`, so the seeded run still checks the full path. |
| O7 | Some of zuko's own hook scripts start one git process for each file in a loop, such as `secret-scan.sh:129`. A slice that changes such a loop can get a scale finding. | flag | spec p3 | user | Resolved | Judge them like any other code. The slice's Load row decides, and a loop over a handful of staged files stays below the size that matters. |
| O8 | Scenario 3 said "the branch adds a module-level dict _seen_requests in invoice_api/gateway.py that stores each request id and never removes one", growing by about 20,000 entries a day. Scenario 4 said the clean twin "makes one HTTP call for each of the 3 currencies". | flag | build | user | Decided alone | Chose: the growing dict is `_rendered` in `routes/invoices.py`, up to about 48,000 entries a month, and the currency loop is one `db.run` total for each currency. In the first seeded run the clean twin got 6 findings of its own: a per-worker request-id cache is wrong under 4 workers, and an outside HTTP call fails the export when the service is down. Other: keep both, and accept findings on the clean twin, which fails Done when 2. Undo: revert `8d52562`, and put back the old scenarios 3 and 4. 2026-11-30 |
| O9 | The decisions were drafted with the five numbers after the highest on `main`. goal-check (#161) merged to `main` during this build and took the first two of them. | flag | build | user | Decided alone | Chose: renumber this work's entries to follow the highest (D195 to D199), and change each mention in the specs, prompts and tests. Other: keep the old numbers, and `decisions.py check` fails on two entries with the same number. Undo: none needed; the numbers name the same entries. 2026-11-30 |
| O10 | The Interface and the Approach told no story, and the Approach gave its analogy as plain prose. story-flow (#160) merged to `main` during this build and checks each new spec for numbered steps, a **Like:** line and a **Where it stops:** line. | flag | build | user | Decided alone | Chose: add one walked example with numbered steps to the Interface, and put both analogies on **Like:** and **Where it stops:** lines. Other: leave the text, and the Stop hook fails this spec on every branch stacked on it. Undo: revert the commit that adds them. 2026-11-30 |
| O11 | The ship gate failed on 6 commit subjects: 4 merge commits from taking `main` in, and 2 subjects over 72 characters. | flag | ship | user | Decided alone | Chose: squash the branch into one commit on `main`, with your approval; the review's fix commits `a5e8ac3`, `933fa1a` and `c748bb9` are now part of it, and the Review lines keep their old names, which `backup/scale-lens-pre-squash` still holds. Other: keep the history, and the gate stays red. Undo: reset the branch to `backup/scale-lens-pre-squash`. 2026-11-30 |
| O12 | target-wrappers (#151) merged to `main` while this PR's CI ran, and took the three numbers after goal-check's. The PR then conflicted on `CHANGELOG.md`, `DECISIONS.md`, `OVERVIEW.md` and `README.md`. | flag | ship | user | Decided alone | Chose: rebuild the one commit on the new `main`, keep both slices' lines in the four docs, renumber this work's entries again (D195 to D199), and force-push the PR branch, with your approval. Other: a merge commit on top, which fails the naming gate. Undo: reset the branch to `backup/scale-lens-pre-151`. 2026-11-30 |

## Glossary

- **Lens** — one kind of question that the reviewer asks of every diff.
- **Load row** — the row in each spec's plan that says how much data or traffic to expect.
- **Breaks first row** — the row under it that says what fails at 10 times the load.
- **I/O** — work that leaves the process: a database query, an HTTP request, a subprocess or a file open.
- **Race** — two runs at the same moment both pass a check that only one should pass.
- **e2e** — an end-to-end test: it runs the whole slice the way a user does.
- **Blind verifier** — a verifier that sees the claim and the code, but not the reviewer's reasoning.
- **Lead** — a possible defect whose trace is complete except for one fact that the review cannot see.
- **Seeded run** — one real `/review` on a test repo with planted problems. Its output is saved in the spec.
- **Clean twin** — the same code as a planted problem, written the safe way.
- **gunicorn** — a Python web server that runs several worker processes at once.
- **invoice-api** — the small Flask test repo under `scripts/tests/fixtures`, which earlier review slices use.
