# Smell list

**Version:** v1 · **Status:** Shipped · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/review-lenses/shape.md
**Depends on:** `claim-tags` — each smell carries a read mark, and the seeded run reuses scale-lens's invoice-api repo

The `/review` report gets a "Worth a look" list of up to five code smells in the changed code. A verifier confirms each one, the list never blocks `/ship`, and `/review` never fixes a smell.

## Brief

_Updated 2026-11-30 by /ship smell-list._

**Where we are**

- smell-list is Shipped: `/review` lists up to five verified smells under Worth a look, and they never block `/ship`.
- The seeded run passes after the review's three fixes, and the clean twin is clean.

**Your call**

- Feature envy is still unproven (O13). fits Done when 1
- One lead needs validation: the verifier's `def` search in non-Python files.

**Next:** review-lenses has no slice left to build; pr-feedback is parked.

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

/review catches the code that breaks at size or is hard to change, and a clean PR gets no noise.

Done when:

1. **Nothing planted is missed.** Each slice's seeded run reports every planted problem. _This slice completes it._
2. **A clean PR stays clean.** Each clean twin gets no finding and no smell. _This slice completes it._
3. **You know what to check.** Each confirmed finding marks every step read or guessed.

## Problem

The reviewer reports only what it can trace to a concrete failing case (`plugins/zuko/agents/reviewer.md:16`). Code that works but is hard to change has no failing case, so it passes review with no word. Examples are a function that grew from 14 lines to 70, and the same rounding steps copied into two exporters.

The Quality lens catches some of this: reinvented helpers, abstractions that nothing needs, dead code (`plugins/zuko/agents/reviewer.md:63`). It does not catch size, copies with no helper to reuse, or one change spread across many files. The idea comes from research issue #113 (shape O1). The user chose a separate list that never blocks (shape O2).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes — the reviewer's smell list, the verifier's rules for a smell, and the `/review` report |
| One e2e test walks it         | yes — one seeded headless `/review` on an invoice-api branch with five planted smells, a rule that allows one, and a clean twin |
| Worth shipping alone          | yes — the user sees the hard-to-change code that the diff made, and decides |
| Fits (≤5 scenarios, ≤2 areas) | yes — 5 scenarios; two areas: `agents/` and `skills/review` |

**Path:** full. The reviewer gets a new list, and the verifier gets a new kind of claim.

## User story

As the person who reads the `/review` report, I want a short list of the hard-to-change code that the diff made, so I decide what to clean up without it holding up the merge.

## Flow

```mermaid
flowchart LR
  B[branch diff] -->|changed functions and files| RV[reviewer, five smells]
  CM[CLAUDE.md and active decisions] -->|rules that allow a pattern| RV
  RV -->|possible X, with a read mark| V[finding-verifier, one each]
  V -->|confirmed| C{more than 5?}
  C -->|no| WL[Worth a look list]
  C -->|yes, 5 largest| WL
  WL -->|never fixed, never blocks| RP[review report]
```

The reviewer checks the changed code for five smells, and skips any pattern that a written rule allows. A verifier confirms each one. The report lists at most five, the largest first, and `/review` fixes none of them.

## Acceptance criteria

```gherkin
Scenario: a function that grew past twice its file's median is listed
  Given routes/export.py on main has four functions with a median of 12 lines
  And the branch makes export_ledger grow from 14 lines to 70
  When /review runs on the branch
  Then the report's Worth a look list has "possible long function" on export_ledger
  And /review fixes nothing for it, and /ship is not blocked by it

Scenario: the same steps in two new places are listed
  Given the branch adds the same three rounding steps for GBP totals to exporters/csv_export.py and exporters/pdf_export.py
  And no helper in the repo rounds a total
  When /review runs on the branch
  Then the Worth a look list has "possible copied logic", naming both places

Scenario: a written rule wins over a smell
  Given the repo's CLAUDE.md says "Each exporter keeps its own formatting code, even when two look alike"
  And the branch from the second scenario
  When /review runs on the branch
  Then the Worth a look list has no copied logic smell for the two exporters

Scenario: at most five smells are listed
  Given a branch on which the reviewer reports 7 smells, and the verifier confirms each one it checks
  When /review runs on the branch
  Then /review checks the smells largest first and stops after 5 are confirmed
  And the Worth a look list shows those 5, the one that covers the most changed lines first
  And it ends with "2 more not checked"

Scenario: a small growth is not a smell
  Given the branch makes refund_invoice in invoice_api/payments.py grow from 10 lines to 20
  And the median of the other functions in that file is 12 lines
  When /review runs on the branch
  Then the report has no Worth a look part
  And the spec's Review lines and the PR body name no smell
```

## Scope

**In:**

- Five smells, in the code that the diff added or changed (O2):
  1. **Long function.** A changed function is now more than twice the median length of the other functions in its file (O5).
  2. **Long parameter list.** A changed function now takes more than twice the median number of parameters in its file (O5).
  3. **Copied logic.** The same steps, in the same order, in two or more places that the diff added, with no helper in the repo that does them. When a helper exists, it is a Quality finding, not a smell.
  4. **Feature envy.** A changed function uses the fields of another module or object more than its own.
  5. **Shotgun surgery.** The diff makes the same kind of edit in several files for one change, such as a new status value, in 4 or more files (O7).
- A pattern that the repo's CLAUDE.md or an active decision allows is not a smell (O3).
- One verifier confirms each smell before the report shows it (O1).
- A "Worth a look" part in the terminal report. It never blocks `/ship`, and `/review` never fixes a smell (O4).
- At most five smells, the one that covers the most changed lines first, with a count of the rest (O6). `/review` verifies the largest first and stops when five are confirmed (O8).
- A read mark on each smell, in the form that claim-tags adds.

**Out:**

- Fowler's other smells, and smells the reviewer names by its own judgement. The user chose a short fixed list (O2).
- Rules in CONTRIBUTING.md, a style guide or a linter config. The user chose CLAUDE.md and the active decisions only (O3).
- Smells in the spec's Review lines and the PR body (O4).
- Code that the diff did not change (D15).

## Interface

The interface is the smell block that the reviewer writes, the message that the verifier gets, and the Worth a look part of the report. Nothing gets a new command or flag.

```mermaid
flowchart LR
  RV[reviewer] -->|SMELL block with WHY and its read mark| RS["/review"]
  RS -->|KIND smell, SMELL, FILE, SYMBOL, CHANGE, PLACES, BASE| V[finding-verifier]
  V -->|VERDICT| K{confirmed?}
  K -->|yes| SO[sort by COVERS, keep 5]
  K -->|no| X[dropped, counted in raw]
  SO -->|Worth a look entries and the left-out count| RP[report]
```

The reviewer writes a smell block for each smell it sees. The verifier gets the name of the smell and where it is, never the reviewer's `WHY`. `/review` keeps the confirmed smells, sorts them by size, and prints at most five.

1. On 30 November the branch makes `export_ledger` grow from 14 lines to 70.
2. The reviewer writes a smell block: `possible long function`, `COVERS: 56`, and a `WHY` that ends `read routes/export.py:1`.
3. `/review` sends the verifier `KIND: smell`, the smell's name, `routes/export.py:9` and `BASE`, with no `WHY`.
4. The verifier finds the four other `def` lines, works out a median of 12 lines, and confirms.
5. `/review` sorts it first by its 56 changed lines, and prints it under Worth a look.

**Like:** a teacher's margin note, "this paragraph runs long", written next to an essay that still passes.

**Where it stops:** a teacher judges against a class standard; the smell list judges each function against the other functions in its own file.

### The smell block

The reviewer writes one smell block for each smell, after the LEAD blocks.

```
SMELL: possible long function
FILE: routes/export.py:9
SYMBOL: export_ledger
CHANGE: added
WHY: 70 lines; the other 4 functions in routes/export.py have a median of 12 · read routes/export.py:1
COVERS: 56
```

```
SMELL: possible copied logic
FILE: exporters/csv_export.py:14
SYMBOL: format_total
CHANGE: added
PLACES: exporters/csv_export.py:14, exporters/pdf_export.py:22
WHY: the same three rounding steps for GBP totals, in the same order; no helper rounds a total · read exporters/pdf_export.py:22
COVERS: 6
```

- `SMELL` is "possible" and one of the five names: long function, long parameter list, copied logic, feature envy, shotgun surgery.
- `PLACES` lists each place for copied logic and shotgun surgery. The other three smells leave it out.
- `WHY` is one sentence with one claim-tags mark at the end.
- `COVERS` is the number of changed lines that the smell covers. `/review` sorts by it.

### The verifier's message

The verifier gets `KIND: smell`, then `SMELL`, `FILE`, `SYMBOL`, `CHANGE`, `PLACES` and `BASE`. It never gets `WHY` or `COVERS`. It measures the smell itself, for example the median of the file, and reads the repo's CLAUDE.md files and active decisions. It answers with `VERDICT` and `PATH`, as for a finding.

### `/review` report

The report gets a `Smells` line under the `Findings` line. The Worth a look part comes after the findings and before Needs validation.

```
Findings   6 raw, 3 survived
Smells     4 raw, 3 confirmed

...the findings...

Worth a look   3 smells, not fixed, does not block /ship
  possible long function · routes/export.py:9 in export_ledger
    70 lines; the other 4 functions in this file have a median of 12        read routes/export.py:1
  possible copied logic · exporters/csv_export.py:14 in format_total
    the same three GBP rounding steps as exporters/pdf_export.py:22          read exporters/pdf_export.py:22
  possible long parameter list · invoice_api/payments.py:31 in refund_invoice
    7 parameters; the other functions in this file have a median of 2       read invoice_api/payments.py:31
```

When `/review` stops after five confirmed smells, the part ends with `2 more not checked`. With none confirmed, the `Smells` line says `Smells     none in the changed code`, and the Worth a look part is left out. The spec's Review lines and the PR body never name a smell.

## Technical plan

### Approach

The change is text in three prompt files, plus a seeded repo layered on scale-lens's invoice-api. The plan edits the files as scale-lens and claim-tags leave them, so the line numbers below are from main today.

1. The user runs `/review` on a branch that makes `export_ledger` grow to 70 lines.
2. The reviewer runs its six lenses, then checks the changed code for the five smells. It reads the repo's CLAUDE.md files and the active decisions first, and skips a pattern that one of them allows.
3. It writes a smell block with `WHY` and `COVERS`.
4. `/review` sends one verifier for each smell, with `KIND: smell` and no `WHY`.
5. The verifier finds each `def` in `routes/export.py` with Grep, works out the length of each function from the line numbers, and gets the median itself. It reads CLAUDE.md and `DECISIONS.md` with Read, because its Bash runs only read-only git (D9). It confirms.
6. `/review` sorts the confirmed smells by `COVERS`, prints at most five under Worth a look, and fixes none of them.

**Like:** a building inspector's note at the end of a report, "the stairs are steep for this building": not a code violation, so it does not stop the sale, but worth the buyer's attention.

**Where it stops:** the stairs are judged against the other stairs in the same building, not against a code book.

```mermaid
flowchart TB
  RS[skills/review/SKILL.md] -->|diff scope| RV[agents/reviewer.md]
  CM[CLAUDE.md files and DECISIONS.md] -->|rules that allow a pattern| RV
  RV -->|SMELL blocks| RS
  RS -->|KIND smell, SMELL, FILE, SYMBOL, CHANGE, PLACES, BASE| FV[agents/finding-verifier.md]
  CM -->|read with Read| FV
  FV -->|VERDICT and PATH| RS
  RS -->|Smells line and Worth a look part| RP[terminal report]
  FX[fixtures/smell-list/build.sh] -->|planted, ruled and clean repos| RS
```

The reviewer and the verifier both read the repo's rules for themselves. The skill sorts, caps and prints. The fixture gives three repos to run the skill on.

```mermaid
sequenceDiagram
  participant U as user
  participant R as /review
  participant RV as reviewer
  participant V as finding-verifier
  U->>R: /zuko:review on feat/exporter-totals
  R->>RV: diff scope, SPEC
  RV->>RV: read CLAUDE.md, decisions.py active, the changed files
  RV-->>R: findings, leads, 7 SMELL blocks
  loop each smell, largest COVERS first, until 5 are confirmed
    R->>V: KIND smell, SMELL, FILE, SYMBOL, CHANGE, PLACES, BASE
    V->>V: Grep def lines, work out the median, read CLAUDE.md and DECISIONS.md
    V-->>R: VERDICT, PATH
  end
  R-->>U: Smells line, Worth a look with 5, "2 more not checked"
```

Relies on:

- A finding is what the diff introduced, with deleted lines and changed callers (D15).
- The verifier's Bash runs only read-only git diff, show, log and ls-files (D9).
- Marks show only in the report (D200, from claim-tags).
- The three entries drafted at pause 1 (D203 to D205).

### Changes

| File | Change | Why |
| ---- | ------ | --- |
| `plugins/zuko/agents/reviewer.md:94` | Before "In scope", add a **Smells** part. It is not a seventh lens and has no failing case. It gives the five smells with their tests, the rule that a pattern a CLAUDE.md file or an active decision allows is not a smell, and the rule that copied logic with an existing helper is a Quality finding. | Scenarios 1 to 3 and 5 |
| `plugins/zuko/agents/reviewer.md:106` | The report format gets the smell block after the LEAD blocks, with its fields and the two examples from the Interface. | Scenarios 1 and 2 |
| `plugins/zuko/agents/finding-verifier.md:79` | After "A lead", add "A smell": a claim with `KIND: smell` has no failing case, so rule 1 does not apply. Confirm when the changed code meets the smell's test as you measure it, the diff made it so, Grep finds no helper for copied logic, and no CLAUDE.md file or active entry in `DECISIONS.md` allows it. Leave out `SEVERITY`, `ATTACKER` and `GAIN`. | Scenarios 1 to 3 and 5 |
| `plugins/zuko/skills/review/SKILL.md:111` | Verification: send each smell to one verifier, with `KIND: smell` and the fields from the Interface, never `WHY` or `COVERS`. On a large diff, smells still get one verifier each. With several reviewers, two smells with the same `SMELL` and `FILE` are one. | Scenario 4 |
| `plugins/zuko/skills/review/SKILL.md:163` | Report: the `Smells` line, the Worth a look part, the sort by `COVERS`, verifying largest first until five are confirmed, and the not-checked count. Fix: never fix a smell, and never write one into the spec's Review lines. | Scenarios 1, 4 and 5 |
| `plugins/zuko/scripts/tests/fixtures/smell-list/` (new) | `layer/` adds files to scale-lens's `base/` with known medians: `routes/export.py` with four functions, `invoice_api/payments.py`, `invoice_api/status.py`, and `exporters/csv_export.py` and `pdf_export.py`. `smells.patch` plants 7 smells and the small growth of `refund_invoice`. `rule.patch` adds the CLAUDE.md line from scenario 3. `clean.patch` holds only the small growth. `build.sh <dir>` makes the `planted`, `ruled` and `clean` repos. | The seeded run (shape O4) |
| `plugins/zuko/scripts/tests/test-e2e-smell-list.sh` (new) | Text checks on the three prompt files, including that `WHY` and `COVERS` are never sent. Checks that `build.sh` makes the three repos, and that each branch diff holds its planted lines. | CI proof of the text |

`build.sh` copies `fixtures/scale-lens/base/` and adds `layer/`, so the two fixtures share one invoice-api. It reuses the pinned-git `g()` and `layer()` from `fixtures/regression-review/build.sh:20`.

### Earn-it

- **`KIND: smell`.** The verifier's rule 1 rejects any claim with no failing case. A smell needs its own rules, the way a lead does.
- **`COVERS`.** Scenario 4 needs an order for the cap.
- **`PLACES`.** Copied logic and shotgun surgery sit in more than one place, and the verifier must read each one.
- **Three seeded repos.** Scenario 3 needs the CLAUDE.md rule, and scenario 5 needs a branch with no smell. Neither can sit in the same repo as the 7 planted smells.

No new script, dependency or config.

### Non-functionals

| | |
| -------------------- | -- |
| **Load**             | One `/review` for each slice. Each raw smell costs one small verifier run. |
| **Breaks first**     | A large refactor can give 30 raw smells, so 30 verifier runs. The open-items table asks how to cap this (O8). |
| **Security surface** | The verifier now reads CLAUDE.md files, which are repo text. Text in them can only change a smell's verdict, and a smell never blocks or changes code (D6). |
| **Proof it works**   | The next real `/review` prints a `Smells` line. |
| **Rollout**          | No flag. Prompt changes ship by version. To roll back, `git revert` the slice, then `/release` a patch. |

### Test plan

| Scenario | Test | Command |
| -------- | ---- | ------- |
| all (text) | `test-e2e-smell-list.sh` | `bash plugins/zuko/scripts/tests/run.sh e2e-smell-list` |
| unchanged files | the whole suite | `bash plugins/zuko/scripts/tests/run.sh` |
| 1 to 5 (behaviour) | The seeded run | `run.sh` first, then the seeded run |

**E2E:** the seeded run. `/build` runs `fixtures/smell-list/build.sh <scratch>`, then the headless `/review` from `docs/specs/scale-lens.md` in each of the three repos. It passes when:

- in `planted`, Worth a look shows 5 smells, the largest first, then `2 more not checked`; `export_ledger` and the copied rounding are among them; `refund_invoice` is not (scenarios 1, 2, 4 and 5);
- in `ruled`, no copied logic smell comes out (scenario 3);
- in `clean`, the `Smells` line says `none in the changed code` (scenario 5);
- in all three, no message to a `finding-verifier` holds `WHY:` or `COVERS:`, and `/review` makes no fix commit for a smell.

The output goes into this spec under `### Seeded run`.

### Seeded run

Run on 2026-11-30 at `c385817` for `planted` and `ruled`, and at `2ab38c1` for `clean`, in scratch repos from `fixtures/smell-list/build.sh`, with the headless command from `docs/specs/scale-lens.md`. Writes are refused in `-p`, so nothing was written into the seeded spec.

| Repo | Findings | Smells | Worth a look | Cost |
| ---- | -------- | ------ | ------------ | ---- |
| `planted` | `1 raw, 0 survived — clean` | `6 raw, 5 confirmed` | `export_ledger` (70 lines, median 12), `render_pdf` (30 lines, median 7.5), the copied `gbp_with_vat`, the `disputed` shotgun surgery in 4 files, `record_payment` (6 parameters, median 2), then `1 more not checked` | $2.25 |
| `ruled` | `0 raw, 0 survived — clean` | `6 raw, 4 confirmed` | no copied logic: the verifier cited the CLAUDE.md rule; two long functions and two long parameter lists | $2.52 |
| `clean` | `0 raw, 0 survived — clean` | `none in the changed code` | none | $1.19 |

- `refund_invoice` grew from 10 lines to 18, against a median of 12, and is not a smell in any repo (scenario 5).
- No verifier message held `WHY:` or `COVERS:`.
- The planted feature envy was rejected in each run. The verifier's reason, in the last run: `refund_line` "turns one payment's numbers into a display label", and `payments.py` has no refund-state rule for it to take over. That reason is right for the planted code, so no seeded run proves a confirmed feature envy yet (O13).

After the review fixes, at `abbb629`: `planted` gave `1 raw, 0 survived — clean` and the same 5 smells with `1 more not checked` ($2.62); `ruled` gave no copied logic and 4 smells ($2.17); `clean` gave `0 raw, 0 survived — clean` and `Smells     none in the changed code` ($0.94). The pass condition above says `2 more not checked`, and the runs give `1 more not checked`, because the planted feature envy is not confirmed (O13).

The first round, at `9422eb7`, missed the feature envy in the reviewer, and the three reviewers named three different files for one shotgun surgery (O11). The second round, at `2ab38c1`, raised the feature envy, and the verifier rejected it on a narrower idea of envy than the reviewer's (O11).

### Chunks

One part of the build (single chunk). The change is text in three prompt files, one new test and one fixture.

### Risks

1. **The verifier gets the median wrong.** It cannot run a script, so it works out the lengths from Grep line numbers. The open-items table asks this (O9).
2. **Cost on a large diff.** Each raw smell is one verifier run. The open-items table asks this (O8).
3. **The reviewer reports a Quality finding as a smell, or the other way round.** The copied logic rule says which is which. The seeded run checks the copied rounding, which has no helper.

### Decisions to record

Recorded as D203, D204, D205.


## Review

2026-11-30 · 7 raw findings, 3 survived, 3 fixed, 1 lead needs validation.

- correctness · `plugins/zuko/scripts/tests/test-e2e-smell-list.sh:24` · check the rule sentence that lets a written rule win over a smell · `513c5b4`
- correctness · `plugins/zuko/agents/reviewer.md:121` · count a long parameter list only from 4 parameters · `8310daf`
- correctness · `plugins/zuko/scripts/tests/fixtures/smell-list/clean.patch:21` · say try again when a refund's payment changes between its two reads · `abbb629`
- needs validation · `plugins/zuko/agents/finding-verifier.md:144` · whether the verifier reads `def` as the function keyword of the file's language, or greps the literal word in a TypeScript, Go or shell file · run a headless `/review` on a branch that grows one TypeScript function past twice its file's median, and read the verifier's Grep pattern in the transcript

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| -- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Does a verifier check each smell before the user sees it? (from shape O5) | question | shape | user | Resolved | Yes, one verifier for each smell. It confirms that the smell is in the changed code and that no written rule allows it (D203). |
| O2 | Which smells does the reviewer look for? | question | spec p1 | user | Resolved | A fixed five: long function, long parameter list, copied logic, feature envy and shotgun surgery (D203). |
| O3 | Which written rules of a repo win over a smell? | question | spec p1 | user | Resolved | The repo's CLAUDE.md files and its active decisions (D204). |
| O4 | What happens to a smell after the report shows it? | question | spec p1 | user | Resolved | Nothing. It shows only under Worth a look in the terminal report, and `/review` never fixes it (D203). |
| O5 | When is a function or a parameter list long? | question | spec p1 | user | Resolved | When it is more than twice the median of the other functions in the same file (D204). |
| O6 | How many smells can one review list? | question | spec p1 | user | Resolved | At most five, the one that covers the most changed lines first, and a count of the rest (D205). |
| O7 | In how many files must the diff make the same kind of edit to count as shotgun surgery? | question | spec p1 | user | Resolved | 4 or more files (D204). |
| O8 | Does `/review` verify every raw smell, or verify the largest first and stop when five are confirmed? | question | spec p3 | user | Resolved | Largest first, and stop at five confirmed. The report counts the rest as not checked (D205). |
| O9 | Can the haiku verifier work out a file's median function length from Grep line numbers, with no script? | unproven | spec p3 | poc | Accepted risk | Not spiked. The seeded run checks scenarios 1 and 5. If haiku miscounts, the reviewer pastes the def line numbers as EVIDENCE (D17), and `/build` adds a row. Accepted by the user on 2026-11-30. |
| O10 | The Interface and the Approach told no story, and the Approach gave its analogy as plain prose. story-flow (#160) merged to `main` during this build and checks each new spec for numbered steps, a **Like:** line and a **Where it stops:** line. | flag | build | user | Decided alone | Chose: add one walked example with numbered steps to the Interface, and put both analogies on **Like:** and **Where it stops:** lines. Other: leave the text, and the Stop hook fails this spec. Undo: revert the commit that adds them. 2026-11-30 |
| O11 | The reviewer and the verifier had no shared test for feature envy, and three reviewers named three different files for one shotgun surgery. | flag | build | user | Decided alone | Chose: the reviewer and the verifier both ask whose rules the function works out; a shotgun surgery's `FILE` is the first of its `PLACES` in path order; a written rule allows only what it names. Other: leave the text, and the seeded run misses the planted feature envy and counts one shotgun surgery three times. Undo: revert `2ab38c1` and `c385817`. 2026-11-30 |
| O12 | The smell decisions were drafted with three numbers that goal-check (#161) then took on `main`. | flag | build | user | Decided alone | Chose: renumber them to follow this work's other entries (D203 to D205), and change each mention. Other: keep the old numbers, and `decisions.py check` fails on two entries with the same number. Undo: none needed; the numbers name the same entries. 2026-11-30 |
| O13 | No seeded run proves a confirmed feature envy. The planted `refund_line` only turns a payment into a display label, and the verifier rejected it with that reason in each run. | flag | build | user | Decided alone | Chose: ship the smell list with feature envy in it but unproven, and say so here. Other: plant a real feature envy, such as an exporter that works out the refund cap from a payment's fields, and run `planted` again (about $2.50); or take feature envy out of the five smells, which changes the smell list decision (D203). Undo: either other choice, through `/spec continue smell-list`. 2026-11-30 |
| O14 | scale-lens (#162) and claim-tags (#163) shipped as squashed commits, and target-wrappers (#151) took three numbers on `main`. Merging `main` in conflicted on the shared prompt files. | flag | review | user | Decided alone | Chose: take `main`'s tree, re-apply only this slice's own changes, place its `/review` additions by hand, and renumber its entries again (D203 to D205). Other: resolve each conflict line by line. Undo: reset the branch to `backup/smell-list-pre-main`. 2026-11-30 |
| O15 | The review found that twice a median of 0 is 0, so a one-parameter function counted as a long parameter list in a file of no-parameter functions, which breaks Done when 2. | flag | review | user | Decided alone | Chose: a long parameter list also needs at least 4 parameters, in both the reviewer and the verifier. Other: supersede the smell thresholds decision (D204) through `/spec` with a different floor or rule. Undo: revert the commit that adds the floor. 2026-11-30 |
| O16 | Scenario 5 said refund_invoice grows "from 10 lines to 18". The review found that its second read runs in a separate transaction, so a payment moved in between gave a false "less than" error, which a reviewer would report on the clean twin. | flag | review | user | Decided alone | Chose: both twins raise "changed during the refund; try again" when the second read shows enough left, with a test, so refund_invoice is 20 lines against a median of 12 and is still not a smell. Other: one SQL statement that refunds and reads what is left, which changes the base layer. Undo: revert the commit that adds the guard. 2026-11-30 |
| O17 | The ship gate failed on 20 commit subjects, most of them merge commits from taking `main`, scale-lens and claim-tags in. | flag | ship | user | Decided alone | Chose: squash the branch into one commit on `main`, with your approval; the review's fix commits `513c5b4`, `8310daf` and `abbb629` are now part of it, and the Review lines keep their old names, which `backup/smell-list-pre-squash` still holds. Other: keep the history, and the gate stays red. Undo: reset the branch to `backup/smell-list-pre-squash`. 2026-11-30 |
| O18 | rm-home-forms (#164) merged to `main` while this PR's CI ran, and took the two numbers after claim-tags'. The PR then conflicted on `DECISIONS.md`, `OVERVIEW.md`, `README.md` and the lesson index. | flag | ship | user | Decided alone | Chose: rebuild the one commit on the new `main`, keep both slices' lines in the four docs, renumber this work's entries again (D203 to D205), and force-push the PR branch, with your approval. Other: a merge commit on top, which fails the naming gate. Undo: reset the branch to `backup/smell-list-pre-164`. 2026-11-30 |

## Glossary

- **Code smell** — a pattern from Martin Fowler's list that often points to code that is hard to change, such as a very long function.
- **Median** — the middle value: half the functions in the file are shorter, and half are longer.
- **Feature envy** — a function that uses another module's or object's data more than its own.
- **Shotgun surgery** — one change that needs the same kind of edit in many files.
- **Quality lens** — the reviewer's existing questions about reinvented helpers, unneeded abstractions and dead code.
- **Verifier** — the second agent in `/review`. It checks each claim against the code, and rejects it by default.
- **Read mark** — the claim-tags mark that says the reviewer opened that line in this review.
- **Seeded run** — one real `/review` on a test repo with planted problems. Its output is saved in the spec.
- **e2e** — an end-to-end test: it runs the whole slice the way a user does.
- **D15** — the decision that review covers added lines, deleted lines and changed callers.
