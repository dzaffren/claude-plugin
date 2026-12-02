# decided-rows

**Version:** v1 · **Status:** Shipped · **Type:** Bug · **Project type:** CLI/Library

**Shape doc:** docs/specs/strix-findings/shape.md
**Depends on:** None

The ship gate fails a choice made without you (a `Decided alone` row) that it cannot read: a row with an unescaped pipe, a Status cell in another case, a short row or an ID in lower case. Today each of these exits 0, and the PR body leaves the choice out or cuts its Undo (report row N6).

## Brief

_Updated 2026-12-03 by /ship decided-rows._

**Where we are**

- Shipped: the ship gate fails a choice made without you that it cannot read, and names the row and the fix.
- `/review` found 3 gaps, all fixed. `test-pr-body.sh` has 83 passing checks, and `test-e2e-decision-pr.sh` has 21.
- The decision is recorded (D220). PR #170 took the first number I had drafted, so this one moved.

**Your call**

- Nothing waits for you. `check-open-items.sh` still ignores a lower-case `open` Status (O2, accepted risk).

**Next:** none, this is the last slice of strix-findings. The tracked-file overwrite gap (fence-git O4) needs `/shape continue strix-findings`.

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

zuko's guards stop every command that the v2.8.0 pentest showed slips past them.

Done when:

1. **Each bypass blocked.** Each command in the v2.8.0 report's Findings and Needs validation, except N1, has a test that runs the real hook and gets a block. _This slice completes it._
2. **Safe commands still pass.** The release step's own commands and the whole suite pass on each slice's branch. _This slice completes it._
3. **Next pentest clean.** The v2.9.0 report and its Strix run list none of these commands again.

## Problem

`/ship` builds the PR body's "Your call" part from the `Decided alone` rows in the spec's open-items table (ledger), and `verify-ship-gates.sh` checks each row has Chose, Other and Undo. Both read the rows through `decided()` in `pr_body.py:75`. It splits a row on each `|` that has no `\` before it, and keeps a row only when it has 7 cells and `cells[5]` is exactly `Decided alone`. Any other row is skipped with no word.

On 2026-12-02 I ran each row below through `pr_body.py check` in a spec with a Review run line. Each exited 0:

| Row | What the gate did |
| --- | ----------------- |
| `\| O1 \| use a \| b pipe \| flag \| build \| user \| Decided alone \| Chose: a. Other: b. Undo: c. 2026-12-02 \|` | Read 8 cells, took `user` as the Status, and said "`Decided alone`: no rows" |
| `\| O1 \| x \| flag \| build \| user \| decided alone \| Chose: a. Other: b. Undo: c. 2026-12-02 \|` | Said "no rows" |
| `\| O1 \| x \| flag \| build \| Decided alone \| Chose: a. Other: b. Undo: c. 2026-12-02 \|` (no Owner) | Said "no rows" |
| `\| o1 \| x \| flag \| build \| user \| Decided alone \| Chose: a. Other: b. Undo: c. 2026-12-02 \|` | Said "no rows" |
| `\| O1 \| x \| flag \| build \| user \| Decided alone \| Chose: a. Other: b. Undo: run a \| b. 2026-12-02 \|` | Counted 1 row, and cut the Undo to "run a" |

So a choice that Claude made without the user can be left out of the PR body, with the gate green. The user reads "Nothing was decided without you."

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | Yes. The row reader, the gate that calls it, and the rule in `ledger.md` that tells the writer how to write a row. |
| One e2e test walks it         | Yes. `test-e2e-decision-pr.sh` runs the real gate on a spec with each unreadable row, and on one with an escaped pipe. |
| Worth shipping alone          | Yes. A `Decided alone` row can no longer drop out of the PR body without a failed gate. |
| Fits (≤5 scenarios, ≤2 areas) | Yes. 5 scenarios, one area: the ship gate's row reader. |

**Path:** light. A bug fix in 3 files, with no new interface, data or dependency. Pause 2 is skipped, and pauses 1 and 3 are one stop.

## Flow

```mermaid
flowchart LR
    S["spec: Open items table"] -- "table rows" --> D["decided() in pr_body.py"]
    D -- "7 cells, Status exactly `Decided alone`" --> R["row read: Chose, Other, Undo"]
    D -- "a cell says decided alone, but the row is not that" --> U["unreadable: problem line"]
    D -- "no cell says it" --> N["not a `Decided alone` row: skipped"]
    R -- "check passes" --> V["verify-ship-gates.sh: exit 0"]
    R -- "render" --> P["PR body: Your call"]
    U -- "exit 1, the row and the fix" --> F["verify-ship-gates.sh: fails"]
```

The reader keeps a row it can read, fails a row that says `decided alone` in any cell and is not readable, and skips every other row.

1. On 2 December, `/review` adds `| O4 | Chose a | b pipe | flag | review | user | Decided alone | Chose: a. Other: b. Undo: revert. 2026-12-02 |`.
2. `decided()` finds the cell `Decided alone` and counts 8 cells.
3. `check` prints "O4  the row has 8 cells, a ledger row has 7. Write a pipe inside a cell as \|, and end the row with a pipe." and exits 1. The gate fails, and `/ship` stops before the push.

**Like:** a mail clerk who sorts letters by the name on the envelope. Today a letter with the name smudged goes in the bin. After this, the clerk puts it on the desk and says so.

**Where it stops:** the reader checks only a row where a cell says `decided alone`. A row with no such cell, such as one with the Status `Decided` only, is not found (O1).

## Acceptance criteria

```gherkin
Scenario: a pipe inside a Decided alone row fails the gate
  Given a spec with a Review run line and the row
    "| O4 | Chose a | b pipe | flag | review | user | Decided alone | Chose: keep the pipe. Other: drop the cell. Undo: git revert 4e1f9a2. 2026-12-02 |"
  When "pr_body.py check" and "pr_body.py render" read the spec
  Then each exits 1, and prints "O4  the row has 8 cells, a ledger row has 7. Write a pipe inside a cell as \|, and end the row with a pipe."
  And render prints nothing to stdout
  And the same holds for an Answer that holds a pipe: "... Undo: run a | b. 2026-12-02 |"

Scenario: a Status in another case fails the gate
  Given a spec with a Review run line and the row
    "| O5 | Scenario 3 had no VAT field. | flag | build | user | decided alone | Chose: drop it. Other: add it. Undo: git revert 9c1d2e3. 2026-12-02 |"
  When "pr_body.py check" reads the spec
  Then it exits 1, and prints "O5  the Status reads \"decided alone\". Write it as Decided alone."
  And "Decided Alone" and " DECIDED ALONE " fail the same way

Scenario: a short row or an ID in lower case fails the gate
  Given a spec with a Review run line
  When its ledger has "| O6 | x | flag | build | Decided alone | Chose: a. Other: b. Undo: c. 2026-12-02 |" (6 cells, no Owner)
  Then "pr_body.py check" exits 1, and prints "O6  the row has 6 cells, a ledger row has 7. ..."
  And a row "| o7 | x | flag | build | user | Decided alone | Chose: a. Other: b. Undo: c. 2026-12-02 |" prints "o7  the ID reads \"o7\". Write it as O7."

Scenario: an escaped pipe, and a row that only mentions the words, pass
  Given a spec with a Review run line
  When its ledger has "| O8 | x | flag | review | user | Decided alone | Chose: run a \| b. Other: c. Undo: d. 2026-12-02 |"
  And "| O9 | The build decided alone to skip a test. | flag | build | user | Resolved | Yes, as chosen. 2026-12-02 |"
  Then "pr_body.py check" exits 0 and says "Decided alone: 1 row, with Chose, Other and Undo"
  And "pr_body.py render" prints O8's Chose as "run a \| b", and O9 is not in Your call

Scenario: every spec that passed the gate still passes
  Given test-pr-body.sh and test-e2e-decision-pr.sh with their current cases
  When the whole suite runs
  Then each current case still gives its current result, and `pr_body.py check` still exits 0 on each Shipped spec in docs/specs
```

## Scope

**In:**

- `decided()` reads each row of the Open items table. A row with a cell that reads `decided alone` in any case, with any marks or spaces around or between the words (bold, backticks, a full stop), must have 7 cells, an ID of `O` and a number, and the Status cell exactly `Decided alone`. When it does not, `check` and `render` print one problem line for it, and exit 1 (O1).
- The problem line names the row's first cell, says what is wrong, and says the fix. The three lines are in Scenarios 1 to 3.
- `ledger.md` › "Deciding alone" says: write the Status as `Decided alone`, write a pipe inside a cell as `\|`, and end the row with a pipe.
- The docstring of `pr_body.py` says what the reader fails.

**Out:**

- A row of another Status with the same fault, such as `| O3 | a | b pipe | ... | Resolved | ... |` (9 cells). Two shipped specs have such rows (`mermaid-placeholder.md`, `pentest.md`), and the gate does not read them. It reads only `Decided alone` rows (O1).
- `check-open-items.sh` ignores a Status of `open` in lower case, so `/build` starts with that row. It is not in the v2.8.0 report (O2). `/shape continue strix-findings` can place it.
- Reading the bad row leniently, in any case or by joining the cells that a pipe split. See the drafted entry.

## Technical plan

### Approach

`decided()` in `pr_body.py` already walks the Open items lines. It now also decides, for each line that holds a cell equal to `decided alone` and is not a clean row, what is wrong with it. `read()` already turns problems into exit 1 for both `check` and `render`, and `verify-ship-gates.sh` already turns a `check` failure into a gate problem. So no caller changes.

Relies on: the entry drafted below (D220). It follows the lesson that a gate must never pass what it did not read (`docs/learnings/gate-scanned-nothing-is-not-a-pass.md`).

```mermaid
flowchart TB
    subgraph lib["scripts/lib/pr_body.py"]
        RD["read :148"] -- "Open items lines" --> DC["decided :75"]
        DC -- "rows" --> RD
        DC -- "problems (new)" --> RD
        RD -- "problems" --> M["main :206"]
    end
    VG["verify-ship-gates.sh :36"] -- "check <spec>" --> M
    SH["/ship: render <spec>"] --> M
    M -- "exit 1, problem lines" --> VG
```

`read` collects the rows and the problems that `decided` now returns, and `main` exits 1 with them for `check` and for `render`.

```mermaid
sequenceDiagram
    participant S as /ship
    participant G as verify-ship-gates.sh
    participant P as pr_body.py check
    participant D as decided()
    S->>G: docs/specs/export-csv.md
    G->>P: check docs/specs/export-csv.md
    P->>D: the Open items lines
    D-->>P: no rows, problem "O4 the row has 8 cells, a ledger row has 7. ..."
    P-->>G: stdout problem line, exit 1
    G-->>S: "- O4  the row has 8 cells ..." and exit 1
```

The gate prints the problem and `/ship` stops, so the row is fixed before the push.

1. `/ship` runs the gate on the spec.
2. The gate runs `check`, and `decided()` finds an 8-cell row with a `Decided alone` cell.
3. `check` exits 1 with the problem line, and the gate lists it. The user, or `/ship`, fixes the row and runs it again.

**Like:** a sorting clerk with a desk for letters that do not fit the slots, so none goes in the bin.

**Where it stops:** a letter with no name on it at all is not a `Decided alone` row. A row that never says `decided alone` in a cell is not found (O1).

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/lib/pr_body.py:75` | `decided(ledger)` returns `(rows, problems)`. For each row line under Open items, it splits the cells as now. A line with a cell that reads `decided alone` after `casefold()`, with each run of non-word characters turned into one space, is "meant". A meant row passes only with 7 cells, an ID that matches `O[0-9]+`, and `cells[5] == "Decided alone"`. A meant row that fails adds one problem. The first failing check wins, in the order cell count, ID, Status. A line that is not meant is skipped as today. `ROW` becomes any line that starts with `\|`, so a row with a bad ID is seen. The header and the separator are skipped by their first cell `ID` and by cells of only `-:` and spaces. | Scenarios 1 to 4, and the fix list in Scope |
| `plugins/zuko/scripts/lib/pr_body.py:148` | `read()` takes the problems from `decided()` and adds them to its own list, before the Chose, Other and Undo checks. | Scenarios 1 to 3, for check and render |
| `plugins/zuko/scripts/lib/pr_body.py:1` | The docstring says what a row must have, and that a row that says `decided alone` and does not match fails. | Keeps the comment true |
| `plugins/zuko/references/ledger.md:145` | Two lines after the "Deciding alone" row example text, as their own paragraph: write Status as `Decided alone`, write a pipe inside a cell as `\|`, and end each row with a pipe. | The writer is Claude, and the rule is where it reads. |
| `plugins/zuko/scripts/tests/test-pr-body.sh:48` | Cases for the 5 rows in Problem, the 3 case forms, a row with no closing pipe, the escaped pipe, a row that only mentions the words, and a header-only table. The existing cases stay. | Scenarios 1 to 4 |
| `plugins/zuko/scripts/tests/test-e2e-decision-pr.sh` | After the existing "no Undo" refusal, run the real gate on a spec with an 8-cell row and on one with `decided alone`, and see exit 1 and the problem line. | Scenarios 1 and 2, through the gate |

Reusing: `CELL`, `masked()`, `sections()`, `listed()`, `check()` and `render()`, all in `pr_body.py`. The test file's `write_spec`, `run` and `expect_*` helpers.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| The "meant" test in `decided()` | Scenarios 1 to 4: a row can drop out in 5 ways today, and one test over the cells finds all 5 |
| One line in `ledger.md` | Scenario 1: the writer is Claude, and it writes the row from that file |

No new function, file, flag or dependency.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One more pass over the lines of the Open items table, a few dozen at most. |
| **Breaks first**     | Nothing scales here. The gate runs once for each `/ship`. |
| **Security surface** | The user's own spec file is the only input, read as text. No network, no secret, nothing stored. |
| **Proof it works**   | `/ship` prints "O4  the row has 8 cells, a ledger row has 7. Write a pipe inside a cell as \|, and end the row with a pipe." for a spec with that row. |
| **Rollout**          | The next zuko release, with no flag, because the gate has no switch. Rollback: revert the commit. |

### Test plan

| Scenario | Test | Command | Point |
| -------- | ---- | ------- | ----- |
| 1. A pipe fails the gate | `test-pr-body.sh`: a pipe in What, a pipe in Answer, and render prints nothing to stdout | `bash plugins/zuko/scripts/tests/run.sh pr-body` | 1 |
| 2. A Status in another case | `test-pr-body.sh`: `decided alone`, `Decided Alone` and padded capitals | `bash plugins/zuko/scripts/tests/run.sh pr-body` | 1 |
| 3. A short row, a lower-case ID | `test-pr-body.sh`: 6 cells, no closing pipe and `o7` | `bash plugins/zuko/scripts/tests/run.sh pr-body` | 1 |
| 4. An escaped pipe and a mention pass | `test-pr-body.sh`: the `\|` row reads whole, and the Resolved row is skipped | `bash plugins/zuko/scripts/tests/run.sh pr-body` | 2 |
| 5. Passing specs still pass | the whole suite, and `check` on each Shipped spec | `bash plugins/zuko/scripts/tests/run.sh` | 2 |

**E2E:** `test-e2e-decision-pr.sh`. It runs the real `verify-ship-gates.sh` on a spec in a scratch git repo, as `/ship` does.

### Chunks

`Single chunk`. One part of the build owns all 4 files.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| A Shipped spec has a row that the new rule fails. | The test runs `check` on each Shipped spec in `docs/specs` before and after. A real failure is fixed in that spec, and added as a row. |
| A row mentions `decided alone` as its whole cell by chance, such as an Answer of `Decided alone`. | The row then fails with its cell count or Status, and the user reads the line. A loud false failure is the safe side. |
| The 8-cell rows in `mermaid-placeholder.md` and `pentest.md` stay unread. | They are Resolved rows, and the gate reads only `Decided alone` rows (O1). |

### Decisions to record

Recorded as D220.

## Review

2026-12-02 · 3 raw findings, 3 survived, 3 fixed.

- A10 Mishandling of Exceptional Conditions · `plugins/zuko/scripts/lib/pr_body.py:90` · a Status in bold, backticks or with a full stop is read as a choice made without you · `c978429`
- coverage · `plugins/zuko/scripts/lib/pr_body.py:42` · tests for a gap of two spaces, a tab and a non-breaking space between the words · `c978429`
- quality · `docs/specs/decided-rows.md:93` · the Gherkin rows had backticks that the code does not read, and they are back as written · `7a1bac8`

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | How wide is "a row the gate cannot read"? Only a row that says `decided alone` in a cell, or every row under Open items? | question | spec p1 | user | Resolved | Only a row with a cell that equals `decided alone` in any case. Other rows are not checked. 2026-12-02 |
| O2 | `check-open-items.sh` ignores a Status of `open` in lower case, so `/build` starts with that row. Fix it in this slice? | flag | spec p1 | user | Accepted risk | Left out: it is not in the v2.8.0 report, and it is a second script. `/shape continue strix-findings` can place it. 2026-12-02 |
| O3 | 6 checks in `test-e2e-chrome-lookup.sh` and `test-e2e-node-lookup.sh` fail on this machine, because it has no `node`. | flag | build | user | Decided alone | Chose: leave them red, because `origin/main` fails the same 6 checks. Other: install Node and run them here. Undo: run `bash plugins/zuko/scripts/tests/run.sh` on a machine with Node. 2026-12-02 |
| O4 | `/review` sends each finding to a verifier agent. I reproduced the first two findings with my own commands and skipped the agent. | flag | review | user | Decided alone | Chose: trust my own reproduction of the marked Status rows and the backticked scenario rows. Other: send each finding to a `finding-verifier`. Undo: run `/review decided-rows` again. 2026-12-02 |

_Never delete this section or its rows. See references/ledger.md._

## Glossary

- **Decided alone** — a ledger row for a choice that `/build`, `/review` or `/ship` made without the user. `/ship` copies it into the PR body.
- **Ledger** — the Open items table in a spec. A row is a question, a choice or a risk, and it is never deleted.
- **Unescaped pipe** — a `|` inside a table cell with no `\` before it. Markdown reads it as the end of the cell.
- **Gate** — `verify-ship-gates.sh`, a script that `/ship` runs. It exits 1 when a check fails, and `/ship` stops.
- **Fail closed** — when a check cannot read its input, it fails and says so. It does not pass.
- **Lenient reading** — reading a malformed row by guessing what the writer meant.
- **e2e** — end-to-end: one test that walks the whole slice as it really runs.
- **Pentest** — a test that attacks the code on purpose. `/release` runs one on each release.
