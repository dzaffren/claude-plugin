# idea-goal

**Version:** v1 · **Status:** Shipped · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** `plain-words` — both slices change `verify-gates.sh` and `spec-template.md`, so this slice builds after plain-words merges

`/shape` writes each idea's goal and its Done when points, and every doc and stop from `/shape` to `/ship` then shows them. A check fails a new shape or spec with no goal.

## Goal

**Locked:** 2026-11-26, by the user after the read-back. Copied from the shape.

You keep each idea's goal in sight from `/shape` to `/ship`, and you understand every zuko reply well enough to decide.

Done when:

1. **Goal shown everywhere.** Each reply from `/shape` to `/ship`, and the top of each shape and spec, shows the goal line and its points. _This slice completes it, with cto-brief._
2. **Goal checked at ship.** `/ship` and `/status` say which points are met, and which slice still owes each one.
3. **Plain words in files.** The word check passes on each shape and spec: no zuko label used alone, no listed metaphor and no listed hard word.
4. **You follow a real idea.** On the next real idea, you read each reply to the end and can say what it decided, with no re-explaining. You judge this point.

## Problem

The user loses an idea's goal between `/shape` and `/ship`. `/shape` asks "How would you know this worked?" but writes no answer into `shape.md` (`plugins/zuko/skills/shape/SKILL.md:62`). No later stage reads a goal, so none can show one.

A real example: the user shaped ask-up-front in October 2026. Its slice 2, ste-voice, shipped on 2026-10-12 with the sentence rules only. Nothing in its `shape.md` said that the goal was plain replies. Six weeks later the replies were still hard to read, and no stage had shown the gap.

Two recent specs, `drop-board.md` and `plain-words.md`, copied a `**Goal (from the shape):**` line in by hand. No step in the skills asks for it, and no check reads it.

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes: the shape and spec skills write the goal, the stage skills show it, and the Stop hook checks it |
| One e2e test walks it         | yes: a new shape with no Goal fails the check, the same shape with a Goal passes, and a spec that copies it passes |
| Worth shipping alone          | yes: the next idea that the user shapes has its goal in the files, and each stop shows it |
| Fits (≤5 scenarios, ≤2 areas) | yes: 5 scenarios, in `skills/` and `scripts/` |

**Path:** full. The slice adds a new section to every new shape and spec, and a new check.

## User story

As the person who runs zuko, I want each stop to show the idea's goal and its Done when points, so that I can tell whether the work still heads to the goal.

## Flow

```mermaid
flowchart LR
    U((User)) -- "answers 'how would you know it worked'" --> SH["/shape"]
    SH -- "read-back story, goal line, points" --> U
    U -- "yes, that's it" --> SH
    SH -- "## Goal, Completes column" --> SD[shape.md]
    SD -- "goal copied in at pause 1" --> SP["/spec"]
    SP -- "## Goal" --> SF["{slice}.md"]
    SF -- "goal line and points" --> ST["each stop: /spec, /build, /review, /ship"]
    ST -- "opens with the goal" --> U
    GC["Stop hook goal check"] -- "fails a new doc with no Goal" --> SD
    GC -- "fails a new doc with no Goal" --> SF
```

The user answers `/shape`'s questions until Claude can tell the idea back as a story. The user then says "yes, that's it", and `/shape` writes the goal into `shape.md`. `/spec` copies it into each slice's spec. Each later stop opens with it. The Stop hook fails a new doc that has no goal.

## States

```mermaid
stateDiagram-v2
    [*] --> Asking: /shape starts
    Asking --> ReadBack: Claude can tell the story, and each point has a yes-or-no test
    ReadBack --> Asking: user says not yet, or corrects it
    ReadBack --> Locked: user says "yes, that's it"
    Locked --> [*]: shape.md written with ## Goal
```

The goal is locked once. After that, no answer at a pause changes it.

## Acceptance criteria

```gherkin
Scenario: /shape locks the goal only after the read-back
  Given the user runs "/shape refund export" on 2026-12-02
  And the user says "finance should pull a month of refunds into a spreadsheet without asking an engineer"
  When Claude tells the idea back as a story, with the goal line and three Done when points
  And the user answers "not yet: point 2 should say any month, not only last month"
  Then /shape asks again, and does not write the goal
  When the user answers "yes, that's it" to the next read-back
  Then docs/specs/refund-export/shape.md has a "## Goal" with "**Locked:** 2026-12-02", the goal line and three numbered points
  And each row of its slice table names the points that the slice completes

Scenario: /spec copies the goal in, or asks for one
  Given docs/specs/refund-export/shape.md has a locked goal with three points
  When the user runs "/spec refund-csv"
  Then docs/specs/refund-csv.md has the same "## Goal", and it marks the points that refund-csv completes
  When the user runs "/spec fix-vat-rounding" with no shape
  Then pause 1 asks for a goal line and its Done when points, and the spec gets a "## Goal"

Scenario: Each stop opens with the goal
  Given docs/specs/refund-csv.md has a "## Goal"
  When /build, /review or /ship reaches its last reply for refund-csv, or /spec stops at a pause
  Then the reply opens with the goal line and its three points
  When /build runs on docs/specs/rm-forms.md, an old spec with no goal
  Then the reply opens with "Goal: none, older shape" and goes on

Scenario: An answer at a pause does not change the goal
  Given docs/specs/refund-csv.md has the goal "finance pulls any month of refunds into a spreadsheet"
  When the user answers at pause 1 "also email the file to the bank every Friday"
  Then the "## Goal" section stays as it was locked
  And the reply says that the answer does not fit the goal, and does not take it
  When the user runs "/shape continue refund-export" and asks to change point 2
  Then /shape runs the three lock tests again, and writes a new Locked line
  And the old goal stays as a Resolved row in the open-items table

Scenario: A new shape or spec with no Goal fails the check
  Given docs/specs/refund-export/shape.md is new on this branch and has no "## Goal"
  When the turn ends
  Then the Stop hook fails with "docs/specs/refund-export/shape.md has no ## Goal section"
  And the same shape with a "## Goal" but no Completes column in its slice table fails
  And docs/specs/guard-leads/shape.md, an old shape on the base branch with no goal, passes
```

## Scope

**In:**

- `/shape` asks with no question limit. It locks the goal only after three tests pass: Claude tells the idea back as a story with a real example, each point has a yes-or-no test, and the user says "yes, that's it" (shape O27).
- `shape.md` gets a `## Goal` with a Locked line, one goal line and two to four Done when points.
- The slice table gets a Completes column: the points that each slice completes.
- `/spec` copies the goal line and every point into each new spec, and marks the points that the slice completes (O3).
- `/spec` asks for a goal at pause 1 when there is no shape, or when the shape is old and has no goal (shape O3, O2).
- Each stop opens with the goal line and its points: each `/spec` pause, and the last reply of each stage from `/shape` to `/ship`. Progress notes do not repeat it (O4).
- An old doc with no goal: the stop says "Goal: none, older shape" in one line and goes on. Nothing is written into the old file (shape O8, O1).
- No answer at a pause changes a locked goal (shape O25). The user changes it only by asking, through `/shape continue <idea>`, which runs the lock tests again (O5).
- A check in `verify-gates.sh` fails a new shape or spec with no `## Goal`, and a new shape with no Completes column. A doc that is already on the base branch passes (shape O26, O1, O6).

**Out:**

- The four-part reply (Goal, Where we are, Your call, Next), and the brief at the top of each file: `cto-brief`, slice 4.
- Which points are met at `/ship`, and the count in `/status`: `goal-check`, slice 6.
- A Goal for the seven old shapes and the old specs (shape O8).
- Stories and analogies outside the read-back: `story-flow`, slice 5.
- `/release` and the helper stages (shape O30).

## Interface

Three readers use the goal: the user reads it at each stop, Claude copies it from doc to doc, and the Stop hook checks it.

```mermaid
flowchart LR
    SH["/shape step 6"] -- "writes ## Goal and the Completes column" --> SD["shape.md"]
    SD -- "goal line, points, Completes cell" --> SP["/spec pause 1"]
    SP -- "writes ## Goal, points marked" --> SF["{slice}.md"]
    SF -- "goal line and points" --> ST["stop reply: /spec, /build, /review, /ship"]
    SD -- "## Goal, ## Slices header" --> GC["verify-gates.sh goal check"]
    SF -- "## Goal" --> GC
    GC -- "one line for each finding" --> C[Claude]
```

`/shape` writes the goal, and `/spec` copies it with this slice's points marked. Each stop reads it from the spec. The goal check reads both docs and tells Claude what is missing.

1. On 2 December 2026, `/shape refund-export` writes `## Goal` with three points, and a Completes column that gives refund-csv points 1 and 2.
2. `/spec refund-csv` copies the goal into `refund-csv.md`, and marks points 1 and 2 "_This slice completes it._".
3. Each stop of refund-csv opens with the goal line and its three points.
4. At Stop, the goal check reads both docs and prints one line for each missing part.

**Like:** a trip plan on the fridge, that each person on the trip copies onto their own list.

**Where it stops:** anyone can change a note on the fridge. The goal changes only through `/shape continue`.

### The `## Goal` section in a shape

It goes right before `## Problem`, so that a shape and a spec start the same way. `cto-brief` puts its brief right above it (cto-brief O5). The goal-thread shape is older, and keeps its Goal after Problem.

```markdown
## Goal

**Locked:** 2026-12-02, by the user after the read-back.

Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when:

1. **Any month.** Finance picks a month and gets every refund in it.
2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.
3. **No engineer.** Finance does it alone, with no ticket.
```

- One goal line, then two to four numbered points.
- Each point starts with a short bold name, so a stop can name it.
- A point is written so that it can be checked. Its yes-or-no test is said in the read-back, not written in the doc (O10).

### The Completes column

The slice table gets a Completes column, right after Slice:

```markdown
| # | Slice | Completes | What ships | Why this order |
|---|-------|-----------|------------|----------------|
| 1 | refund-csv | 1, 2 | ... | ... |
| 2 | finance-button | 3 | ... | ... |
| 3 | vat-columns | none | ... | ... |
```

Each Completes cell is point numbers, such as `1` or `1, 2`, or the word `none`. Each number is a point in the Goal. Text such as "supports 1 and 4" fails the check, so `goal-check` can read the cell with no guess (O8).

### The `## Goal` section in a spec

It goes right before `## Problem`. The Locked line says where the goal came from. The points that this slice completes end with "_This slice completes it._".

```markdown
## Goal

**Locked:** 2026-12-02, by the user after the read-back. Copied from the shape.

Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when:

1. **Any month.** Finance picks a month and gets every refund in it. _This slice completes it._
2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up. _This slice completes it._
3. **No engineer.** Finance does it alone, with no ticket.
```

A spec with no shape, or with an old shape, says "**Locked:** 2026-12-02, by the user at pause 1.".

### The read-back at `/shape`

Before it writes the shape, `/shape` prints the read-back, then asks in the question prompt:

```text
Here is the idea as I understand it.

On 2 December, Aisha in finance needs November's refunds for the bank. Today she asks an engineer, and waits two days. With this idea, she picks November, gets one file, and opens it in Excel.

Goal: Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when, and how each one is checked:
  1. Any month. Yes when a test exports March and gets all 41 March refunds.
  2. Opens in a spreadsheet. Yes when the file opens in Excel and Google Sheets with no fix-up.
  3. No engineer. Yes when Aisha exports a month alone, with no ticket.
```

The question is "Is that the goal?", with the answers "Yes, that's it" and "Not yet". A typed reply is a correction: `/shape` asks again and prints a new read-back.

`/shape continue refund-export` with a request to change the goal runs the same read-back. On "Yes, that's it", it writes a new Locked line and adds a Resolved row with the old goal. It then copies the new goal into each spec of the idea that is not Shipped. A Shipped spec keeps the goal that it shipped with (O9).

### The opening of each stop

Each stop opens with these lines, before anything else:

```text
Goal: Finance pulls any month of refunds into a spreadsheet, without asking an engineer.
  1. Any month              <- this slice
  2. Opens in a spreadsheet <- this slice
  3. No engineer
```

`/shape` prints no "this slice" marks. A doc with no goal that is already on the base branch opens with one line: `Goal: none, older shape.`

An answer at a pause that would change the goal gets this line, and the answer is not taken:

```text
That answer does not fit the goal: "also email the file to the bank every Friday" is not in it. To change the goal, run /shape continue refund-export.
```

### The goal check's messages

The Stop hook adds these lines to its "Spec gate check failed:" list:

```text
- docs/specs/refund-export/shape.md has no ## Goal section. A new shape or spec states its goal.
- docs/specs/refund-export/shape.md has a slice table with no Completes column.
- docs/specs/refund-export/shape.md ## Goal has no **Locked:** line.
- docs/specs/refund-export/shape.md ## Goal has no goal line before its Done when points.
- docs/specs/refund-export/shape.md ## Goal has 5 Done when points. Write 2 to 4.
- docs/specs/refund-export/shape.md slice vat-columns has Completes "supports 3". Write point numbers, such as "1, 2", or "none".
- docs/specs/refund-export/shape.md slice vat-columns has Completes "5", and the Goal has no point 5.
```

The check judges only a doc that is new on this branch. A doc that is already on the base branch gets none of these lines, with a Goal or without one (O1).

## Technical plan

### Approach

One new reference, `references/goal.md`, holds the formats from the Interface section. `/shape`, `/spec`, `/build`, `/review` and `/ship` point to it, as they point to "Asking at a pause" in `ledger.md`. One new script, `lib/goal.py`, checks each new shape and spec at Stop, and `verify-gates.sh` adds its findings to the list.

Relies on: the Stop hooks judge only the docs this work touched (D35), a zuko doc is known by its Version and Status line (D36), every unknown at a pause is asked in the question prompt (D39), each stage prints its whole stop in the terminal (D163), a word check reads the added lines at Stop (D178), and the entries drafted below (D183 to D185).

```mermaid
flowchart TB
    subgraph skills["skills/"]
        SH["shape/SKILL.md"]
        SP["spec/SKILL.md and spec-template.md"]
        ST["build, review, ship SKILL.md"]
    end
    G["references/goal.md"]
    SH -- "read-back, Goal format, Completes column" --> G
    SP -- "copy the goal, ask at pause 1, stop opening" --> G
    ST -- "stop opening" --> G
    VG["verify-gates.sh"] -- "project dir, touched docs" --> GP["lib/goal.py check"]
    GP -- "base_commit, git" --> SS["lib/stop_scope.py"]
    GP -- "closes(line, fence)" --> F["lib/fence.py"]
```

The skills read the formats from one file. At Stop, `verify-gates.sh` gives the touched docs to `goal.py`, which asks git which of them are new.

```mermaid
sequenceDiagram
    participant C as Claude
    participant CC as Claude Code
    participant V as verify-gates.sh
    participant S as stop_scope.py
    participant G as goal.py
    participant Git as git
    C->>CC: ends the turn after writing docs/specs/refund-export/shape.md
    CC->>V: Stop JSON
    V->>S: project dir
    S-->>V: touched docs, refund-export/shape.md among them
    V->>G: check <project> <docs>
    G->>Git: ls-tree <merge-base> -- docs/specs/refund-export/shape.md
    Git-->>G: no entry, so the doc is new
    G-->>V: "path TAB has no ## Goal section..."
    V-->>CC: "Spec gate check failed:" list, exit 2
    CC-->>C: the list, and Claude adds the Goal
```

1. Claude writes a new shape and ends the turn.
2. `verify-gates.sh` gets the touched docs from `stop_scope.py`.
3. `goal.py` asks git whether each doc is on the base branch. This one is not, so it is new.
4. `goal.py` reads its `## Goal` and slice table, and prints each finding.
5. `verify-gates.sh` fails the turn, and Claude fixes the doc.

**Like:** a passport office that checks only new passports. An old passport is never pulled back in for a check, but each new one must have every field.

**Where it stops:** an old doc can still change in this work, and the check still skips it.

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/references/goal.md` | New. The Interface section, word for word: the Goal format in a shape and in a spec, the Completes column, the read-back, the stop opening, the "does not fit the goal" line, and how `/shape continue` changes a goal. | Scenarios 1 to 4 |
| `plugins/zuko/skills/shape/SKILL.md:65` | "Usually three to five questions" goes. Step 1 asks until the three lock tests pass, then prints the read-back from `goal.md`. | Scenario 1 |
| `plugins/zuko/skills/shape/SKILL.md:117` | The step 6 template gains `## Goal` before `## Problem`, and the Completes column in the slice table. The terminal print at `:160` opens with the goal. | Scenarios 1, 3 |
| `plugins/zuko/skills/shape/SKILL.md:175` | Resuming: a request to change the goal runs the read-back again, adds a Resolved row, and copies the new goal into each spec that is not Shipped. | Scenario 4 |
| `plugins/zuko/skills/spec/SKILL.md:32` | Orient: copy the shape's goal and mark this slice's points from its Completes cell. With no shape, or an old shape with no goal, pause 1 asks for one. This holds on the short route too (O12). | Scenario 2 |
| `plugins/zuko/skills/spec/SKILL.md:75`, `:168`, `:234` | Each pause's stop opens with the goal, as `goal.md` says. An answer that would change it gets the "does not fit the goal" line. | Scenarios 3, 4 |
| `plugins/zuko/skills/spec/references/spec-template.md:11` | A `## Goal` section before `## Problem`. | Scenario 2 |
| `plugins/zuko/skills/build/SKILL.md:137`, `skills/review/SKILL.md:165`, `skills/ship/SKILL.md:242` | The last reply opens with the goal, or "Goal: none, older shape." for an old doc. | Scenario 3 |
| `plugins/zuko/scripts/lib/goal.py` | New. `check <project> <path>...` prints one `path TAB message` line for each finding in the Interface section. A doc on the base branch is skipped, found with `git ls-tree --name-only -z <base> -- <rel>`. With no base, it prints `note TAB no base branch, so the goal check judged no doc` and judges nothing (O11). Exit 2 with a reason when git fails or a doc cannot be read. | Scenario 5 |
| `plugins/zuko/scripts/verify-gates.sh:87` | After the word check, run `goal.py check` on each doc in the `docs` array, and add each finding to `problems`. A `note` line goes to stdout, and the turn passes. | Scenario 5 |
| `plugins/zuko/scripts/tests/test-goal.sh` | New unit tests for `goal.py`, and a check that each of the five skills names `goal.md`. | Scenarios 1 to 5 |
| `plugins/zuko/scripts/tests/test-e2e-idea-goal.sh` | New e2e test. | All |
| `test-stop-scope.sh` in `plugins/zuko/scripts/tests/` | Its spec fixture, which a git repo commits as new and expects the gate to pass, gets a short `## Goal`. | Keeps the suite green |
| `test-glossary.sh` in `plugins/zuko/scripts/tests/` | Its passing gate runs in a folder that is not a git repo, so it reads past the goal check's one note. | Keeps the suite green |
| `test-unattended-build.sh`, `test-decision-pr.sh` in `plugins/zuko/scripts/tests/` | They check the exact Read list of `build`, `review` and `ship`, which now names `goal.md`. | Keeps the suite green |

Reusing: `stop_scope.base_commit`, `stop_scope.git` and `stop_scope.GitError` for the base branch and the `ls-tree` call. `pr_body.sections` to read each `## ` section outside code blocks, and `pr_body.CELL` to split table rows. Each module loads its neighbour by path, as `stop_scope.py:27` loads `program.py`. In the tests: `run.sh`'s `expect_exit`, `expect_match` and `expect_no_match`, and the `new_repo` and `g` helpers as `test-stop-scope.sh:10` defines them.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `references/goal.md` | Scenario 3: five skills print the same opening. One file keeps the five the same, as `ledger.md` does for the pause questions. |
| `lib/goal.py` | Scenario 5, and the full Goal format and Completes cells (O7, O8). `glossary.py` and `words.py` check words, not sections, and cannot tell a new doc from an old one. |

No config option, no new dependency, no after-save hook. A missing Goal is normal halfway through a draft, so the check runs only at Stop.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One `python3` and one `git ls-tree` for each touched doc, at each Stop. One to three docs in a normal turn. |
| **Breaks first**     | Nothing at 10 times the docs. Thirty `ls-tree` calls take well under a second. |
| **Security surface** | Claude Code calls the Stop hook. `goal.py` reads only the paths that `stop_scope.py` listed under `docs/specs/`, and gives each to git after `<base>:`. It reads no secrets and stores nothing. |
| **Proof it works**   | "has no ## Goal section" in a "Spec gate check failed:" list, the first time a new shape is saved without one. |
| **Rollout**          | Ships in the next zuko release, with no flag: hooks have no switch. Rollback: remove the `goal.py` call from `verify-gates.sh`, or revert the commit. The skill text stays harmless without the check. |

### Test plan

Each test runs in a scratch git repo with a `main` branch and a work branch, because the verdict depends on what is on the base branch (the test-the-guard-where-it-fires lesson).

| Scenario | Test | Command |
| -------- | ---- | ------- |
| 1. `/shape` locks the goal after the read-back | `test-goal.sh`: `shape/SKILL.md` names `goal.md`, has no "three to five questions", and its template has `## Goal` and Completes | `bash plugins/zuko/scripts/tests/run.sh test-goal` |
| 2. `/spec` copies the goal, or asks for one | `test-goal.sh`: `spec/SKILL.md` and `spec-template.md` carry the rule and the section | same |
| 3. Each stop opens with the goal | `test-goal.sh`: `build`, `review` and `ship` name `goal.md` at their last reply | same |
| 4. An answer does not change the goal | `test-goal.sh`: `goal.md` has the "does not fit the goal" line and the `/shape continue` rule | same |
| 5. The check | `test-goal.sh`: no Goal, no Locked line, 1 or 5 points, no Completes column, "supports 3", and a number with no point each fail; an old shape with no Goal passes; no base branch prints the note and passes; a git failure exits 2 | same |
| What Claude prints at a real stop | by hand, at the next real `/shape` | — |

**E2E:** `test-e2e-idea-goal.sh`. In a scratch repo with `docs/specs/guard-leads/shape.md` on `main`, it writes a new `docs/specs/refund-export/shape.md` with no Goal and runs `verify-gates.sh`. It expects exit 2 and the "has no ## Goal section" line. It adds the Goal from the Interface section with Completes `1, 2`, `3` and `none`, runs the gate again, and expects exit 0. It then writes `docs/specs/refund-csv.md` with the copied goal, and expects exit 0. The old guard-leads shape gets no line. Run it with `bash plugins/zuko/scripts/tests/run.sh test-e2e-idea-goal`.

The whole suite: `bash plugins/zuko/scripts/tests/run.sh`.

### Chunks

`Single chunk`: the build does not split. The skill text and the check share the formats in `goal.md`, and the test fixtures need the check to exist.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| The stop opening is a prompt rule, and no script sees a reply (shape "Not doing"). Claude may skip it. | One file holds the rule, and each skill points to it. The user checks it at the next real `/shape`. |
| A Stop hook's stdout on exit 0 may not show in the chat, so the "no base branch" note may go unseen. I have not checked this. | `/build` checks where the note shows. If it does not show, the note goes to stderr and the reply rule says it. |
| Old fixtures fail when the check is added to `verify-gates.sh`. | The same commit gives each fixture a short Goal. The whole suite runs before the commit. Only the `test-stop-scope.sh` fixture and the `test-glossary.sh` output needed a change. |
| plain-words also changes `verify-gates.sh` and `spec-template.md`. | This branch starts from `feat/plain-words`, and builds after plain-words merges. |
| The goal-thread shape has Completes cells such as "supports 1 and 4", which fail the new format. | It is on the base branch, so the check skips it. `goal-check` reads it as it is, or its spec asks. |

### Decisions to record

Recorded as D183, D184 and D185.

## Review

2026-11-30 · 2 raw findings, 1 survived, 1 fixed.

- correctness · `plugins/zuko/scripts/lib/goal.py:82` · read only the first table under `## Slices` · `3e856f9`

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | How does the check tell an old doc from a new one? | question | spec p1 | user | Resolved | A doc that is already on the base branch is old, and passes with no Goal. Nothing is written into old files. The stop says "Goal: none, older shape". 2026-11-28 |
| O2  | A new spec for a slice of an old shape, which has no goal: does `/spec` ask for a goal at pause 1? | question | spec p1 | user | Resolved | Yes, as for a spec with no shape. Every new spec has a goal. 2026-11-28 |
| O3  | What does a spec copy from its shape: the goal line and every point, or only the points that the slice completes? | question | spec p1 | user | Resolved | The goal line and every point. The points that the slice completes are marked, from the shape's Completes column. 2026-11-28 |
| O4  | Which replies open with the goal: only the stops (each pause and each stage's last reply), or every reply? | question | spec p1 | user | Resolved | Only the stops: each `/spec` pause and the last reply of each stage. 2026-11-28 |
| O5  | The goal is fixed. Can the user still change it on purpose, and how? | question | spec p1 | user | Resolved | Only when the user asks, through `/shape continue <idea>`. It runs the three lock tests again and writes a new Locked line. The old goal stays as a Resolved row. 2026-11-28 |
| O6  | Does the check also fail a new shape whose slice table has no Completes column? | question | spec p1 | user | Resolved | Yes. `goal-check` reads that column, so a new shape must have it. 2026-11-28 |
| O7  | How much of the `## Goal` format does the check read: only that the heading is there, or also the Locked line and two to four points? | question | spec p2 | user | Resolved | The full format: the heading, a Locked line, a goal line, and two to four numbered points. 2026-11-28 |
| O8  | Does the check read each Completes cell, so that `goal-check` can trust it: point numbers, or "none"? | question | spec p2 | user | Resolved | Yes. Each cell is point numbers or "none", and each number is a real point. 2026-11-28 |
| O9  | When `/shape continue` changes a goal, what happens to the specs that copied the old one? | question | spec p2 | user | Resolved | It copies the new goal into each spec of the idea that is not Shipped. A Shipped spec keeps its goal. 2026-11-28 |
| O10 | Where does each point's yes-or-no test live: only in the read-back, or also in the doc? | question | spec p2 | user | Resolved | Only in the read-back. The point's own text is written so that it can be checked. 2026-11-28 |
| O11 | With no base branch, the check cannot tell an old doc from a new one. What does it do? | question | spec p3 | user | Resolved | It judges no doc, and says so in one line. Old docs never fail. 2026-11-28 |
| O12 | Does a bug-fix spec on the short route (light path), with no shape, still need a goal? | question | spec p3 | user | Resolved | Yes, every new spec has a goal: one line and two to four points. 2026-11-28 |
| O13 | The plan said that `goal.py` finds an old doc with `git cat-file -e <base>:<rel>`. That command exits 128 both for a path that is not there and for a git failure, so the check could not tell them apart. | flag | build | user | Decided alone | Chose: `git ls-tree --name-only -z <base> -- <rel>`, which prints nothing for a new doc and exits 0, and fails only when git fails. Other: `cat-file -e`, with each exit 128 read as a new doc. Undo: change `on_base` in `lib/goal.py` to call `cat-file -e`. 2026-11-30 |
| O14 | The Interface listed no message for a Goal with no goal line, but the full format (O7) needs one. | flag | build | user | Decided alone | Chose: `goal.py` prints "## Goal has no goal line before its Done when points.", and the Interface lists it. Other: check only the Locked line and the points. Undo: remove the goal-line test in `goal_findings` in `lib/goal.py`, and its line in the Interface. 2026-11-30 |
| O15 | A new shape with no table under `## Slices` has no Completes column, but no scenario covers it. | flag | build | user | Decided alone | Chose: the check reads a slice table only when one is there, so such a shape gets no Completes line. Other: a new message for a shape with no slice table. Undo: return a message from `slice_findings` in `lib/goal.py` when it finds no rows. 2026-11-30 |
| O16 | The plan said that `/build` checks whether the "no base branch" note on stdout shows in the chat. A build run cannot see the chat, so nobody checked it. | flag | build | user | Decided alone | Chose: the note stays on stdout, as "Goal check: no base branch, so the goal check judged no doc.", and the turn passes. Other: the note on stderr. Undo: add `>&2` to the `note` line in `verify-gates.sh`. 2026-11-30 |
| O17 | `test-e2e-chrome-lookup`, `test-e2e-node-lookup` and `test-e2e-rendered-drift` fail on this machine, which has no Node. | flag | build | user | Decided alone | Chose: leave them red. They fail the same way on `main` at `7626fb0`. Other: install Node and run them. Undo: nothing to undo; run the three tests on a machine with Node. 2026-11-30 |

## Glossary

- **Done when** — a checkable point that says the goal is met, written from the user's own answer.
- **read-back** — Claude tells the idea back to the user as a story, with the goal line and its points, and asks "is that it?".
- **Locked** — the user said "yes, that's it" to the read-back. After that, the goal does not change.
- **base branch** — the branch that this work will merge into, usually `main`. "Old" means a doc that is already there.
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
- **Stop hook** — a script that Claude Code runs when Claude ends its turn. It can fail the turn and send Claude back to fix the doc.
