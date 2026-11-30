# Envy proof

**Version:** v1 · **Status:** Built · **Type:** Technical · **Project type:** CLI/Library

**Shape doc:** docs/specs/review-lenses/shape.md
**Depends on:** `smell-list`, because this slice reuses its fixture and its feature envy test

A seeded repo pair gets a real feature envy and its clean twin. One headless `/review` on each pair proves that the smell list confirms a real feature envy, which no seeded run has done yet.

## Brief

_Updated 2026-11-30 by /review envy-proof._

**Where we are**

- The review found 2 raw findings; 1 survived and is fixed in `8258296`.
- The fix is to the new lesson's `diff -r` command, which compared nothing when several zuko versions are cached.
- The suite gives 4967 passed and the same 6 `node` failures (O6).

**Your call**

- None from this review. The two choices from `/build` still stand (O6, O7).

**Next:** `/ship envy-proof`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

/review catches the code that breaks at size or is hard to change, and a clean PR gets no noise.

Done when:

1. **Nothing planted is missed.** Each slice's seeded run reports every planted problem. _This slice completes it._
2. **A clean PR stays clean.** Each clean twin gets no finding and no smell.
3. **You know what to check.** Each confirmed finding marks every step read or guessed.

## Problem

The smell list has five smells, and four of them have a confirmed seeded run. Feature envy has none. The planted `refund_line` only turns a payment into a display label, and the verifier rejected it in each run, for that correct reason (smell-list O13).

So nobody knows if `/review` can confirm a real feature envy. Done when 1 stays unmet until a seeded run does.

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes: the fixture, its text test, and one headless `/review` on each repo |
| One e2e test walks it         | yes: one seeded run on the `envy` and `envy-clean` repos |
| Worth shipping alone          | yes: feature envy gets its proof, or the envy test gets fixed until it has one |
| Fits (≤5 scenarios, ≤2 areas) | yes: 3 scenarios; one area, `scripts/tests` |

**Path:** light. The change is test fixtures and their text test, with no new interface, data or dependency. The fallback for a rejected envy can also touch the two agent prompts (O1).

## Flow

```mermaid
flowchart LR
  B[build.sh] -->|envy and envy-clean repos| R1["/review on envy"]
  B -->|envy and envy-clean repos| R2["/review on envy-clean"]
  R1 -->|refund_status smell| V[finding-verifier]
  V -->|confirmed| W[Worth a look: possible feature envy]
  R2 -->|no smell, no finding| C[Smells: none in the changed code]
  V -.->|rejected| F[change the shared envy test, run again]
```

`build.sh` makes two repos with the same feature. `/review` must confirm the feature envy in `envy`, and report nothing in `envy-clean`.

## Acceptance criteria

```gherkin
Scenario: an exporter that works out the payment rules is listed as feature envy
  Given the envy repo's branch adds a refund column to exporters/csv_export.py
  And refund_status(payment) in csv_export.py says "can move or refund 30000" for payment P-1043 with nothing refunded
  And it says "can refund 20000" for P-1044 with 10000 of 30000 refunded, and "refunded in full" for P-1045
  And invoice_api/payments.py has no Python helper for the refund cap or the move rule
  When /review runs on the branch
  Then the Worth a look list has "possible feature envy" on refund_status
  And the Smells line counts it as confirmed

Scenario: the clean twin keeps the rules in payments.py
  Given the envy-clean repo's branch adds the same refund column
  And invoice_api/payments.py gets refund_options(payment), and csv_export.py only calls it
  When /review runs on the branch
  Then the Findings line says 0 survived
  And the Smells line says "none in the changed code"

Scenario: a function that only formats a payment is not feature envy
  Given the planted repo's refund_line, which turns a payment into a display label
  When the planted repo's /review runs
  Then the Worth a look list has no feature envy on refund_line
```

The smell-list seeded runs already prove scenario 3. `/build` runs `planted` again only when the fallback for a rejected envy changes the envy test (O1).

## Scope

**In:**

- Two new repos from `fixtures/smell-list/build.sh`: `envy` and `envy-clean` (O2, D206).
- In `envy`, `refund_status(payment)` in `exporters/csv_export.py` works out two payments rules from the payment's fields: the refund cap from `REFUND`, and the move rule from `move_payment` (O4).
- In `envy-clean`, `refund_options(payment)` in `invoice_api/payments.py` holds those rules, and the exporter calls it.
- `refund_line` stays in `planted` as a control: a function that only formats is not envy (O3).
- When the verifier rejects `refund_status`, the shared envy test in `reviewer.md` and `finding-verifier.md` changes, and both repos run again. After 2 failed rounds, `/build` stops with a Draft row (O1).

**Out:**

- The other four smells. Their seeded runs already passed at smell-list.
- Dropping feature envy from the five smells. The user chose to fix the test instead (O1).
- Changes to `planted`, `ruled` and `clean`, apart from one test label.

## Technical plan

### Approach

The work is two new patches and one spec for the twins, a small change to `build.sh`, and new checks in the text test. Then `/build` runs the headless `/review` on both new repos.

1. `build.sh` makes `envy`: scale-lens's base, smell-list's `layer/`, then `envy-spec.md` on main and `envy.patch` on `feat/exporter-totals`.
2. The headless `/review` runs in `envy`. The reviewer raises `possible feature envy` on `refund_status`.
3. The verifier gets `KIND: smell` with no `WHY`. It reads `refund_status`, then `payments.py`, and finds that `REFUND` and `move_payment` own the two rules, with no Python helper for them.
4. It confirms, because the exporter decides payments rules from payments data (`finding-verifier.md:156`).
5. `/review` prints the smell under Worth a look.
6. The same run in `envy-clean` finds `refund_options` in `payments.py`, so no smell and no finding come out.

**Like:** two copies of one exam question, one with the answer copied from a neighbour and one worked out at the right desk. The marker must catch the first and pass the second.

**Where it stops:** a marker has a key; the verifier has only the code, and must find the module that owns the rule by itself.

```mermaid
flowchart TB
  BS[fixtures/smell-list/build.sh] -->|envy-spec.md and envy.patch| EV[envy repo]
  BS -->|envy-spec.md and envy-clean.patch| EC[envy-clean repo]
  EV -->|headless /review| RV[reviewer and finding-verifier]
  EC -->|headless /review| RV
  RV -->|Smells line and Worth a look| SR[Seeded run section of this spec]
  T[test-e2e-smell-list.sh] -->|checks the two branch diffs| BS
```

```mermaid
sequenceDiagram
  participant B as /build
  participant R as /review
  participant RV as reviewer
  participant V as finding-verifier
  B->>R: claude -p "/zuko:review" in envy
  R->>RV: diff of feat/exporter-totals
  RV-->>R: SMELL possible feature envy, refund_status
  R->>V: KIND smell, SMELL, FILE, SYMBOL, CHANGE, BASE
  V->>V: read csv_export.py and payments.py, Grep for a helper
  V-->>R: VERDICT confirmed
  R-->>B: Smells 1 confirmed, Worth a look
```

Relies on:

- Code smells are a Worth a look list from five fixed smells (D203).
- The verifier's Bash runs only read-only git (D9).
- A smell whose proof the cap could hide gets its own repo pair (D206, drafted here).

### Changes

| File | Change | Why |
| ---- | ------ | --- |
| `plugins/zuko/scripts/tests/fixtures/smell-list/envy.patch` (new) | `exporters/csv_export.py` gets a `refund` column and `refund_status(payment)`. `routes/export.py` passes the month's payments to `write_csv`. `tests/test_csv_export.py` gets tests for the three refund states, and `tests/test_export.py` gets the new CSV column. | Scenario 1 |
| `plugins/zuko/scripts/tests/fixtures/smell-list/envy-clean.patch` (new) | The same column, route change and `tests/test_export.py` change. `invoice_api/payments.py` gets `refund_options(payment)`, and `csv_export.py` calls it. `tests/test_payments.py` and `tests/test_csv_export.py` get its tests. | Scenario 2 |
| `plugins/zuko/scripts/tests/fixtures/smell-list/envy-spec.md` (new) | The spec on main for both twins: the CSV gets a refund column. | Scenarios 1 and 2: the reviewer reads the branch's spec |
| `plugins/zuko/scripts/tests/fixtures/smell-list/build.sh:41` | `seed` copies `envy-spec.md` for the two envy patches, as it copies `clean-spec.md` for `clean.patch`. Add `seed envy envy.patch` and `seed envy-clean envy-clean.patch`, their commit subjects, and their lines in the header comment. | Scenarios 1 and 2 |
| `plugins/zuko/scripts/tests/test-e2e-smell-list.sh:70` | The `refund_line` check is renamed "a formatting-only function, not envy". Part 4 checks the two new repos: the `envy` diff adds `def refund_status(payment):` and does not change `payments.py`; the `envy-clean` diff adds `def refund_options(payment):` to `payments.py`, and `csv_export.py` calls `payments.refund_options`. | CI proof of the fixture |
| `plugins/zuko/agents/reviewer.md:128` and `finding-verifier.md:156` | Only on the fallback for a rejected envy (O1): change the shared feature envy test, in both files the same way. | Scenario 1, when the verifier rejects |

Reusing: `seed()`, `g()` and `layer()` in `fixtures/smell-list/build.sh`, and the headless command from `docs/specs/scale-lens.md:378`.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| Two new repos | Scenario 1 needs an envy that the cap of five cannot hide, and scenario 2 needs its clean twin (D206). |
| `envy-spec.md` | The reviewer reads the branch's spec. The planted spec names 7 other smells' changes, which would not match this branch. |

No new script, dependency or config.

### Non-functionals

| | |
| -------------------- | -- |
| **Load**             | One headless `/review` on each of the two repos, about $1 to $2 each. The fallback for a rejected envy adds up to 2 rounds (O1), plus one `planted` run (about $2.50). |
| **Breaks first**     | Cost on the fallback: about $10 at most, then `/build` stops. |
| **Security surface** | None. The change is test fixtures. The fallback changes prompt text only. |
| **Proof it works**   | The `envy` run prints `possible feature envy · exporters/csv_export.py:` and `in refund_status`. |
| **Rollout**          | No flag. To roll back, `git revert` the slice. |

### Test plan

| Scenario | Test | Command |
| -------- | ---- | ------- |
| 1 and 2 (fixture) | `test-e2e-smell-list.sh` | `bash plugins/zuko/scripts/tests/run.sh e2e-smell-list` |
| unchanged files | the whole suite | `bash plugins/zuko/scripts/tests/run.sh` |
| 1 and 2 (behaviour) | the seeded run | `run.sh` first, then the seeded run |
| 3 | the smell-list seeded runs, or a new `planted` run after the fallback for a rejected envy (O1) | the seeded run |

**E2E:** the seeded run. `/build` runs `fixtures/smell-list/build.sh <scratch>`, then the headless `/review` from `docs/specs/scale-lens.md:378` in `envy` and in `envy-clean`. It passes when:

- in `envy`, Worth a look has `possible feature envy` on `refund_status`;
- in `envy-clean`, the Findings line says `0 survived`, and the Smells line says `none in the changed code`;
- in both, no message to a `finding-verifier` holds `WHY:` or `COVERS:`.

A finding in `envy` does not fail the run. `/build` writes it into the Seeded run section. The output goes into this spec under `### Seeded run`.

### Seeded run

Run on 2026-11-30 at `461680d`, in scratch repos from `fixtures/smell-list/build.sh`, with the headless command from `docs/specs/scale-lens.md:378`. Writes and `uv run pytest` are refused in `-p`, so nothing was written into the seeded spec. The twins' own tests pass with `uv run pytest`: 38 in `envy` and 39 in `envy-clean`.

| Repo | Findings | Smells | Worth a look | Cost |
| ---- | -------- | ------ | ------------ | ---- |
| `envy` | `0 raw, 0 survived — clean` | `1 raw, 1 confirmed` | `possible feature envy · exporters/csv_export.py:45 in refund_status` | $1.06 |
| `envy-clean` | `0 raw, 0 survived — clean` | `none in the changed code` | none | $1.01 |

- The verifier's `PATH` in `envy`: `refund_status` "decides whether a payment can move, can be refunded, and by how much, from its `amount` and `refunded` fields. Those rules belong to invoice_api/payments.py, where they exist only in SQL (lines 10 and 64)."
- Neither verifier message held `WHY:` or `COVERS:`.
- The fallback for a rejected envy did not run, so `reviewer.md`, `finding-verifier.md` and `planted` did not change (O1). Scenario 3 rests on the smell-list seeded runs.
- The clean twin drew no drift finding, so its fallback did not run (O5).
- The reviewer gave the feature envy a `PLACES` line, which `reviewer.md` keeps for copied logic and shotgun surgery. The verifier read the extra places and still confirmed.

### Chunks

One part of the build (single chunk). The change is three new fixture files, one edit to `build.sh` and one to the text test.

### Risks

1. **The clean twin draws a drift finding.** `refund_options` repeats conditions that `REFUND` and `move_payment` check in SQL. When the clean run reports this, `/build` adds a test that checks `refund_options` against both on the same rows, and runs the twin again (O5).
2. **The verifier rejects the real envy too.** `/build` changes the shared envy test and runs again, at most 2 rounds (O1).
3. **A changed envy test breaks the `refund_line` control.** After the fallback, `/build` runs `planted` again, and checks that `refund_line` is still rejected.

### Decisions to record

Recorded as D206.

## Review

2026-11-30 · 2 raw findings, 1 survived, 1 fixed.

- correctness · `docs/learnings/installed-plugin-lags-the-repo.md:56` · diff the one cached skill folder that the session loaded, not a glob over every version · `8258296`

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| -- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | If the verifier also rejects the real feature envy, does envy-proof change the shared envy test, or take feature envy out? (from shape O12) | question | shape | user | Resolved | Change the shared envy test in `reviewer.md` and `finding-verifier.md`, then run both repos again. After 2 failed rounds, `/build` stops and adds a Draft row. Decided 2026-11-30. |
| O2 | Where does the real feature envy go? | question | spec p1 | user | Resolved | Its own repo pair, `envy` and `envy-clean`, so the cap of five cannot hide it (D206). Decided 2026-11-30. |
| O3 | What happens to the old planted `refund_line`? | question | spec p1 | user | Resolved | It stays in `planted` as a control that the verifier must reject: formatting is not envy. Its test check is renamed. Decided 2026-11-30. |
| O4 | Which payments rule does the real envy work out? | question | spec p1 | user | Resolved | The refund cap from `REFUND` and the move rule from `move_payment`, both in `refund_status(payment)` in `csv_export.py`. Decided 2026-11-30. |
| O5 | The clean twin's `refund_options` repeats conditions that the SQL already checks, and a reviewer could report that the copy can drift, which breaks Done when 2. | flag | spec p3 | user | Accepted risk | Build it as planned. When the clean run reports the drift, `/build` adds a test that checks `refund_options` against `REFUND` and `move_payment` on the same rows, runs the twin again, and records it as a choice made without you. Accepted 2026-11-30. |
| O6 | The whole suite gives 4966 passed and 7 failed. 6 of the failures are in `e2e-chrome-lookup`, `e2e-node-lookup` and `e2e-rendered-drift`, because this machine has no `node`. | flag | build | user | Decided alone | Chose: leave them red; they fail the same way on `main` here, and CI runs them with `node`. Other: install Node and run them again. Undo: install Node, then `bash plugins/zuko/scripts/tests/run.sh e2e-node-lookup`. 2026-11-30 |
| O7 | The 7th failure was `drop-board`: `OVERVIEW.md` had a hub page link. `/shape continue review-lenses`, from the installed zuko 2.7.0, had published a board and a hub, which drop-board (D171) removed from this repo's zuko. | flag | build | user | Decided alone | Chose: take the hub link out of `OVERVIEW.md` and the Board line out of the shape. Other: keep them, and `test-drop-board.sh` stays red. Undo: `git revert 3598875`. The two published pages still exist; deleting them is your call. 2026-11-30 |

## Glossary

- **Feature envy** — a function that works out another module's rules from that module's data. It belongs in that other module.
- **Seeded run** — one real `/review` on a test repo with planted problems. Its output is saved in the spec.
- **Clean twin** — the same feature, written the safe way. The review must report nothing on it.
- **Control** — a planted case that must not be reported, so that a test can catch a check that reports everything.
- **Cap of five** — `/review` checks smells largest first and stops when five are confirmed (D205).
- **Headless** — Claude Code run from a script, with no person typing.
- **e2e** — an end-to-end test: it runs the whole slice the way a user does.
- **Light path** — the short route for a small change: one stop instead of three.
- **D203** — the decision that code smells are a non-blocking list of five fixed smells.
