# Claim tags

**Version:** v1 · **Status:** Shipped · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/review-lenses/shape.md
**Depends on:** `scale-lens` — the seeded run reuses its planted invoice-api repo

In the `/review` report, each step of a finding's failing case says whether the reviewer read it or guessed it. The user then knows which steps to check by hand, and the verifier stays blind.

## Brief

_Updated 2026-11-30 by /ship claim-tags._

**Where we are**

- claim-tags is Shipped: each step of a `/review` finding's failing case is marked read or guessed, in the report only.
- The seeded run passes, and the review's three fixes are in.

**Your call**

- None.

**Next:** `/review smell-list`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

/review catches the code that breaks at size or is hard to change, and a clean PR gets no noise.

Done when:

1. **Nothing planted is missed.** Each slice's seeded run reports every planted problem.
2. **A clean PR stays clean.** Each clean twin gets no finding and no smell.
3. **You know what to check.** Each confirmed finding marks every step read or guessed. _This slice completes it._

## Problem

A `/review` finding gives its failing case as one sentence (`plugins/zuko/agents/reviewer.md:129`). The user cannot tell which parts of it the reviewer saw in the code and which parts it worked out. For example, "two refund requests reach `create_refund` in two workers at the same moment" rests on how gunicorn shares requests, and no line in the repo shows that.

The verifier already checks every step for itself and rejects a step it did not read (`plugins/zuko/agents/finding-verifier.md:118`). So the gap is on the user's side only. The idea comes from research issue #119 (shape O1). The user chose marks for the user only, so the verifier stays blind (shape O8).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes — the reviewer's finding block and the `/review` report |
| One e2e test walks it         | yes — one seeded headless `/review` on scale-lens's planted invoice-api repo walks all five scenarios |
| Worth shipping alone          | yes — the user sees which step of each finding rests on a guess |
| Fits (≤5 scenarios, ≤2 areas) | yes — 5 scenarios; two areas: `agents/reviewer.md` and `skills/review` |

**Path:** full. The finding block gets a new field, and the report gets a new layout for the failing case.

## User story

As the person who reads the `/review` report, I want each step of a failing case marked read or guessed, so I check the guessed steps by hand before I trust the fix.

## Flow

```mermaid
flowchart LR
  RV[reviewer] -->|opens routes/export.py:18| ST[step marked read, with file:line]
  RV -->|works out how gunicorn shares requests| SG[step marked guessed]
  ST -->|STEPS field| RB[finding block]
  SG -->|STEPS field| RB
  RB -->|CLAIM and fields, no STEPS| V[finding-verifier]
  V -->|confirmed| RP[report shows each step with its mark]
  RB -->|STEPS| RP
```

The reviewer marks each step as it writes the finding. `/review` keeps the steps out of the verifier's message, and puts them in the report only for findings that the verifier confirms.

## Acceptance criteria

```gherkin
Scenario: every step of the query loop finding is read
  Given scale-lens's planted invoice-api repo on feat/ledger-export
  When /review runs on the branch
  Then the scale finding on routes/export.py:18 lists its failing case as numbered steps
  And each step is marked read, with a file:line, such as "read routes/export.py:18" and "read docs/specs/ledger-export.md:146"

Scenario: the race finding marks its guessed step
  Given the same repo, where POST /refunds checks the refund total for payment P-1042 and then inserts
  When /review runs on the branch
  Then the race finding's step "gunicorn runs 4 workers" is marked read, with the OVERVIEW.md line that says it
  And its step "two requests for P-1042 run in two workers at the same moment" is marked guessed

Scenario: each read mark names a line that exists
  Given the report from the first two scenarios
  When each read mark that names a file:line is looked up in the branch, or at BASE for a deleted line
  Then every one of them is a line that exists in that file

Scenario: the verifier sees no steps and no marks
  Given a finding with four marked steps
  When /review sends it to the finding-verifier
  Then the message holds the same fields as today, and no STEPS field, step or mark

Scenario: the spec and the leads stay as they are
  Given /review confirms and fixes the query loop finding
  When it writes the result into the spec's Review part
  Then the fix line has the same four parts as today, with no mark
  And a lead under Needs validation shows its LEAD, UNKNOWN and CHECK, with no mark
```

## Scope

**In:**

- A `STEPS` field in the reviewer's finding block: the failing case as numbered steps, each marked read with its `file:line`, or guessed.
- Read means that the reviewer opened that `file:line`, or saw it in git output, in this review. Every other step is guessed (O2).
- Every step carries a mark, also when all steps are read (O3).
- The report shows the steps with their marks for each confirmed finding (O1).
- The verifier's message has no `STEPS`, the same as it has no `FAILING CASE` today.

**Out:**

- Marks for the verifier. The user chose to keep it blind (shape O8).
- Marks in the spec's Review lines and the PR body. The user chose the terminal report only (O1).
- Marks on a lead. The report never shows a lead's trace, and the lead's one guess is its `UNKNOWN` already.
- A check in each normal `/review` that a read mark was really opened. The seeded run checks it once, against the reviewer's own `Read` events (O4).

## Interface

The interface is one new field in the reviewer's finding block, and the way `/review` prints it. Nothing gets a new command or flag.

```mermaid
flowchart LR
  RV[reviewer] -->|FAILING CASE sentence and STEPS| RB[finding block]
  RB -->|fields without FAILING CASE and STEPS| V[finding-verifier]
  V -->|VERDICT| K{confirmed?}
  K -->|yes| RP[report: failing case, then numbered steps with marks]
  K -->|no| X[dropped, counted in raw]
  RB -->|STEPS kept by /review| RP
```

`/review` holds each finding's `STEPS` while the verifier judges it. Only a confirmed finding prints them.

1. On 30 November the reviewer opens `routes/refunds.py` and `OVERVIEW.md` on the planted branch.
2. It writes the race finding with four steps: three marked `read` with their lines, and "two requests for P-1042 run in two workers at the same moment" marked `guessed`.
3. `/review` sends the verifier the claim, `OVERLAP` and `BASE`, but not `FAILING CASE` or `STEPS`.
4. The verifier confirms the race.
5. The report prints the failing case, then the four steps with their marks in a right-hand column.

**Like:** a recipe card where each step says "tested" or "my guess", so the cook knows which step to watch.

**Where it stops:** a cook can taste as they go; the report reader checks a guessed step only by opening the code.

### The `STEPS` field

`STEPS` comes right after `FAILING CASE`, in every finding of every category. `FAILING CASE` stays one sentence: the input and the wrong outcome. `STEPS` lists the facts that the failing case rests on, one on each line, numbered from 1. Each line ends with ` · ` and its mark:

- `read <file:line>`: the reviewer opened that line in this review.
- `read <command>`: the reviewer saw the fact in the output of a git command in this review, such as `git diff --name-only main...HEAD`.
- `guessed`: no line or output that the reviewer saw in this review shows the fact.

```
FAILING CASE: two £300 refund requests for the £300 payment P-1042 at the same moment
  both pass the check, and £600 goes back.
STEPS:
  1. gunicorn runs 4 workers · read OVERVIEW.md:14
  2. create_refund sums the refunds for P-1042, then inserts a new one · read routes/refunds.py:15
  3. no lock, constraint or transaction covers the sum and the insert · read routes/refunds.py:12
  4. two requests for P-1042 run in two workers at the same moment · guessed
```

```
FAILING CASE: no test calls is_admin with a role of "Admin", the path the new lower() call opens.
STEPS:
  1. is_admin now calls role.lower() · read invoice_api/auth.py:22
  2. no test file changed in the diff · read git diff --name-only main...HEAD
  3. no test calls is_admin with "Admin" · read tests/test_auth.py:1
```

A lead has no `STEPS`. Its `TRACE` and `UNKNOWN` already say what was followed and what is not known.

### `/review` report

The failing case line stays as it is. The steps follow it, indented one more level, with the marks in a column on the right.

```
scale · routes/refunds.py:18 in create_refund
  create_refund reads the refund total and then inserts a refund, with no lock and no constraint.
  Overlap: gunicorn runs 4 workers (OVERVIEW.md:14)
  Failing case: two £300 refund requests for the £300 payment P-1042 at the same moment
    both pass the check, and £600 goes back.
    1. gunicorn runs 4 workers                                             read OVERVIEW.md:14
    2. create_refund sums the refunds for P-1042, then inserts a new one   read routes/refunds.py:15
    3. no lock, constraint or transaction covers the sum and the insert    read routes/refunds.py:12
    4. two requests for P-1042 run in two workers at the same moment       guessed
  Fix: one UPDATE whose WHERE clause checks that the refunds stay within the total.
```

The `Needs validation` part, the spec's `## Review` lines and the PR body do not change.

## Technical plan

### Approach

The change is text in two prompt files: the reviewer's finding block and the `/review` skill. The verifier does not change. The plan edits the files as scale-lens leaves them, so the line numbers below are from main today and move by the scale-lens lines.

1. The user runs `/review` on scale-lens's planted `feat/ledger-export`.
2. The reviewer opens `routes/refunds.py` and `OVERVIEW.md`, and writes the race finding with a `STEPS` field. Step 4 has no line behind it, so it is marked guessed.
3. `/review` sends the verifier every field except `FAILING CASE` and `STEPS`, as it does today for `FAILING CASE`.
4. The verifier confirms the finding.
5. `/review` prints the finding with its failing case and the four marked steps.

**Like:** a witness statement that marks "I saw this" and "I think this happened", kept for the person who reads the file later.

**Where it stops:** a real judge reads the statement; the verifier never does, and checks the scene alone.

```mermaid
flowchart TB
  RV[agents/reviewer.md] -->|finding block with FAILING CASE and STEPS| RS[skills/review/SKILL.md]
  RS -->|fields without FAILING CASE and STEPS| FV[agents/finding-verifier.md, unchanged]
  FV -->|VERDICT| RS
  RS -->|failing case and marked steps| RP[terminal report]
  FX[fixtures/scale-lens/build.sh] -->|planted repo| RS
  T[test-e2e-claim-tags.sh] -->|text checks| RV
  T -->|text checks| RS
  T -->|no STEPS in the verifier| FV
```

The reviewer writes the steps, the skill holds them back from the verifier, and the report prints them. The text test checks all three prompt files.

```mermaid
sequenceDiagram
  participant U as user
  participant R as /review
  participant RV as reviewer
  participant V as finding-verifier
  U->>R: /zuko:review on feat/ledger-export
  R->>RV: diff scope, SPEC docs/specs/ledger-export.md
  RV->>RV: open routes/refunds.py, OVERVIEW.md
  RV-->>R: finding with FAILING CASE and four marked STEPS
  R->>V: CLAIM, CATEGORY, FILE, SYMBOL, SNIPPET, CHANGE, OVERLAP, BASE
  V-->>R: VERDICT CONFIRMED, PATH
  R-->>U: failing case, then steps 1 to 4 with their marks
```

Relies on:

- The reviewer pastes command output as evidence, and the verifier checks it with its read-only git (D17).
- A blind verifier checks each lead's trace (D103).
- A lead in `/review` goes under Needs validation and never blocks `/ship` (D136).
- The scale lens and its seeded repo (D195 to D199, from scale-lens).
- Marks show only in the report (D200, drafted below).

### Changes

| File | Change | Why |
| ---- | ------ | --- |
| `plugins/zuko/agents/reviewer.md:129` | Add `STEPS:` to the finding template, after `FAILING CASE`. Add the three mark forms and the rule for each: read only when the reviewer opened the line or saw the git output in this review, guessed for each other step, and a mark on every step. | Scenarios 1 to 3 |
| `plugins/zuko/agents/reviewer.md:109` | After "the verifier must not see your thinking", add one line: `/review` sends neither `FAILING CASE` nor `STEPS` to the verifier, so mark each step plainly. | Scenario 4 |
| `plugins/zuko/agents/reviewer.md:160` | Add `STEPS` to the four finding examples: the injection, the deleted guard, the coverage and the decisions example. Add them to the two scale examples too. The LEAD template stays without `STEPS`. | Scenarios 1, 2 and 5 |
| `plugins/zuko/skills/review/SKILL.md:124` | "never the `FAILING CASE`, never the scope block" also says "never the `STEPS`". | Scenario 4 |
| `plugins/zuko/skills/review/SKILL.md:160` | The report layout prints the numbered steps under the failing case, with the marks in a right-hand column, for the first two examples. The text under it (`:210`) says that each finding gives its failing case and its marked steps. | Scenarios 1 and 2 |
| `plugins/zuko/scripts/tests/test-e2e-claim-tags.sh` (new) | Text checks: the `STEPS` template line and its three mark forms in `reviewer.md`; `STEPS` in each finding example and not in the LEAD template; "never the `STEPS`" in the skill; the word `STEPS` nowhere in `finding-verifier.md`. | CI proof of the text |

No change to `finding-verifier.md`, `pr_body.py`, the ship gate or the spec's Review lines (scenario 5).

### Earn-it

- **The `STEPS` field.** Scenarios 1 to 3 need each fact on its own line with its own mark. One failing case sentence cannot carry four marks.
- **The git command mark.** A coverage finding's facts come from `git diff --name-only`, not from a line. Without this form, each coverage step would be guessed when it is not.

No new script, dependency or config.

### Non-functionals

| | |
| -------------------- | -- |
| **Load**             | One `/review` for each slice. Each finding gets three to six step lines more. |
| **Breaks first**     | A review with 20 findings prints about 100 step lines more. The report stays a terminal print, and nothing parses it. |
| **Security surface** | None new. The steps are text that the reviewer writes from what it read, and they go only to the terminal. |
| **Proof it works**   | The next real `/review` that confirms a finding prints numbered steps, each with `read` or `guessed`. |
| **Rollout**          | No flag. Prompt changes ship by version. To roll back, `git revert` the slice, then `/release` a patch. |

### Test plan

| Scenario | Test | Command |
| -------- | ---- | ------- |
| all (text) | `test-e2e-claim-tags.sh` | `bash plugins/zuko/scripts/tests/run.sh e2e-claim-tags` |
| unchanged files | the whole suite, which includes `test-e2e-review-leads.sh` and `test-e2e-scale-lens.sh` | `bash plugins/zuko/scripts/tests/run.sh` |
| 1 to 5 (behaviour) | The seeded run | `run.sh` first, then the seeded run |

**E2E:** the seeded run. `/build` runs `fixtures/scale-lens/build.sh <scratch>`, then the headless `/review` from `docs/specs/scale-lens.md` in the `planted` repo. It passes when:

- the query loop finding prints numbered steps, each marked read with a `file:line` (scenario 1);
- the race finding marks the gunicorn step read and the "same moment" step guessed (scenario 2);
- for each read mark that names a `file:line`, the reviewer opened it: a `Read` event whose `parent_tool_use_id` is the reviewer's `Agent` call covers that file and line, or the output of a command that the reviewer ran, such as `grep -n ''`, shows it. `sed -n '<line>p' <file>` also prints a line that holds the fact (scenario 3);
- in the stream-json output, no message to a `finding-verifier` holds `STEPS:` or `FAILING CASE:` (scenario 4);
- the Needs validation part has no marks (scenario 5). Writes are denied in `-p`, so the spec's Review lines are checked by the text test instead.

The output goes into this spec under `### Seeded run`.

### Seeded run

Run on 2026-11-30 at `42db0e4`, in the `planted` repo from `fixtures/scale-lens/build.sh`, with the headless command from `docs/specs/scale-lens.md`. One reviewer and 7 verifiers ran. It cost $1.61. Writes are refused in `-p`, so no fix was applied.

| Finding | Steps | Guessed |
| ------- | ----- | ------- |
| correctness · `routes/export.py:22` in `export_ledger` | 3 | 0 |
| scale · `routes/refunds.py:23` in `create_refund` | 5 | 1: two requests at the same moment |
| scale · `routes/export.py:22` in `export_ledger` | 4 | 0 |
| scale · `routes/invoices.py:20` in `show_invoice` | 5 | 1 |
| coverage · `routes/refunds.py:10` in `create_refund` | 3 | 0 |
| coverage · `routes/invoices.py:15` in `show_invoice` | 3 | 0 |

- Each of the 17 `read file:line` marks names a line that the reviewer saw, in a `Read` call or in the numbered output of `grep -n ''` (scenario 3).
- None of the 7 messages to a `finding-verifier` holds `STEPS:` or `FAILING CASE:` (scenario 4).
- The run had no lead, so the Needs validation part did not print. The text test checks that it never shows a mark (scenario 5).

The first run, at `0920978`, printed steps on only 2 of its 6 findings. The reviewer had written them for all 6 (O6).

After the review fixes, at `080859a`: each of the 5 surviving findings printed its steps, the race marked "two requests for P-1042 run in two workers at the same moment" as guessed, all 16 `read file:line` marks named a line the reviewer saw, and no verifier message held `STEPS:` or `FAILING CASE:` ($1.67).

### Chunks

One part of the build (single chunk). The change is text in two prompt files and one new test.

### Risks

1. **The reviewer marks a step read without opening its line.** Nothing checks this in a normal `/review`. The seeded run checks it once, against the reviewer's own `Read` events in the stream-json output (O4).
2. **A longer report.** Each finding gets three to six lines more. Only confirmed findings print steps, so a clean review stays one line.

### Decisions to record

Recorded as D200.


## Review

2026-11-30 · 4 raw findings, 3 survived, 3 fixed.

- correctness · `plugins/zuko/skills/review/SKILL.md:276` · print the steps of every finding the report keeps · `afd2111`
- correctness · `plugins/zuko/agents/reviewer.md:233` · stop citing the deleted guard as proof that it is gone · `4c9ab8f`
- correctness · `plugins/zuko/agents/reviewer.md:288` · mark an absence across tests/ with the grep that shows it · `080859a`

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| -- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Where do the read and guessed marks show? | question | spec p1 | user | Resolved | In the terminal report only. The spec's Review lines and the PR body stay as they are. |
| O2 | What counts as a read step? | question | spec p1 | user | Resolved | A step whose `file:line` the reviewer opened, or saw in git output, in this review. Every other step is guessed. |
| O3 | What does the report show when every step is read? | question | spec p1 | user | Resolved | A mark on every step, so the format never changes. |
| O4 | Does the stream-json output of a headless `/review` show the reviewer's own Read calls, so that the seeded run can check that each read mark was opened? | unproven | spec p3 | poc | Resolved | Yes, spiked 2026-11-30 for $0.01. In `claude -p --output-format stream-json --verbose`, a subagent's `Read` call is its own event, and its `parent_tool_use_id` is the id of the `Agent` call that started it. Its input has `file_path`, and `offset` and `limit` when it read part of a file. |
| O5 | The Interface and the Approach told no story, and the Approach gave its analogy as plain prose. story-flow (#160) merged to `main` during this build and checks each new spec for numbered steps, a **Like:** line and a **Where it stops:** line. | flag | build | user | Decided alone | Chose: add one walked example with numbered steps to the Interface, and put both analogies on **Like:** and **Where it stops:** lines. Other: leave the text, and the Stop hook fails this spec on every branch stacked on it. Undo: revert the commit that adds them. 2026-11-30 |
| O6 | The first seeded run printed steps on only 2 of the 6 findings, although the reviewer wrote `STEPS` for all 6. The `/review` layout example showed steps on only 2 of its 4 full entries, and `/review` copied that. | flag | build | user | Decided alone | Chose: steps under every entry in the layout, and the rule "Every confirmed finding prints all of its steps, in every category". Other: leave the layout, and scale and coverage findings print no steps, which fails Done when 3. Undo: revert the commit that adds them. 2026-11-30 |
| O7 | The mark `read <command>` said "a git command". In the seeded run the reviewer read code with `grep -n ''` and `grep -rn`, and marked 3 steps with a grep command. All 20 `read file:line` marks named a line it had seen. | flag | build | user | Decided alone | Chose: `read <command>` names any command that the reviewer ran, and a line seen in numbered output is `read <file:line>`. Other: git commands only, which marks a grep fact as guessed when it was seen. Undo: revert the commit that widens it. 2026-11-30 |
| O8 | The marks decision was drafted with the number after the highest on `main`. goal-check (#161) merged to `main` during this build and took that number and the one before it. | flag | build | user | Decided alone | Chose: renumber this work's entry to follow scale-lens's entries (D200), and change each mention. Other: keep the old number, and `decisions.py check` fails on two entries with the same number. Undo: none needed; the number names the same entry. 2026-11-30 |
| O9 | scale-lens shipped as one squashed commit (#162), and target-wrappers (#151) took three more numbers on `main`. Merging `main` in conflicted on every scale-lens file. | flag | review | user | Decided alone | Chose: take `main`'s tree, re-apply only this slice's own changes, renumber its entry again (D200), and give the new race entry in the `/review` layout its four marked steps. Other: resolve each scale-lens conflict by hand, line by line. Undo: reset the branch to `backup/claim-tags-pre-main`. 2026-11-30 |
| O10 | The ship gate failed on 13 commit subjects, most of them merge commits from taking `main` and scale-lens in. | flag | ship | user | Decided alone | Chose: squash the branch into one commit on `main`, with your approval; the review's fix commits `afd2111`, `4c9ab8f` and `080859a` are now part of it, and the Review lines keep their old names, which `backup/claim-tags-pre-squash` still holds. Other: keep the history, and the gate stays red. Undo: reset the branch to `backup/claim-tags-pre-squash`. 2026-11-30 |

## Glossary

- **Failing case** — the concrete input and wrong outcome that a finding claims.
- **Step** — one fact in the failing case, such as "the loop runs one query for each invoice".
- **Read mark** — the reviewer opened that line in this review, and the mark names its `file:line`.
- **Guessed mark** — the reviewer worked the step out, and no line it opened shows it.
- **Verifier** — the second agent in `/review`. It checks each finding against the code, and never sees the reviewer's reasoning.
- **Blind verifier** — a verifier that sees the claim and the code, but not the reviewer's steps.
- **Blind** — the verifier sees the claim and the code, but not the steps or the failing case.
- **e2e** — an end-to-end test: it runs the whole slice the way a user does.
- **Lead** — a possible defect whose trace is complete except for one fact that the review cannot see.
- **Seeded run** — one real `/review` on a test repo with planted problems. Its output is saved in the spec.
- **gunicorn** — a Python web server that runs several worker processes at once.
- **BASE** — the commit where the branch started, which the review measures the diff from.
