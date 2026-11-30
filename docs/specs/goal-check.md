# goal-check

**Version:** v1 · **Status:** Built · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** `idea-goal` — the Done when points and the Completes column; `cto-brief` — the stop layout of `/ship` and `/status`

`/ship` checks each Done when point against what has shipped, and asks the user to confirm each tick. The PR body shows each scenario with its test and the point it serves, and `/status` shows how many points are met.

## Brief

_Updated 2026-11-30 by /build goal-check._

**Where we are**

- Built on `feat/goal-check`. `goal.py points` works out each point's state, and `/ship` asks each tick.
- The PR body gets a Scenarios table, and `/status` prints the goal count.
- `test-goal-check` and `test-e2e-goal-check` pass. Three Node tests fail, as they fail on main (O12).

**Your call**

- Six choices were made without you (O7 to O12). Each row says how to undo it.

**Next:** `/review goal-check`

## Goal

**Locked:** 2026-11-26, by the user after the read-back. Copied from the shape.

You keep each idea's goal in sight from `/shape` to `/ship`, and you understand every zuko reply well enough to decide.

Done when:

1. **Goal shown everywhere.** Each reply from `/shape` to `/ship`, and the top of each shape and spec, shows the goal line and its points.
2. **Goal checked at ship.** `/ship` and `/status` say which points are met, and which slice still owes each one. _This slice completes it._
3. **Plain words in files.** The word check passes on each shape and spec: no zuko label used alone, no listed metaphor and no listed hard word.
4. **You follow a real idea.** On the next real idea, you read each reply to the end and can say what it decided, with no re-explaining. You judge this point.

## Problem

After a slice ships, nothing says whether the idea's goal is closer. `/ship` ends with the next slice's name only (`plugins/zuko/skills/ship/SKILL.md:242`). `/status` shows each slice's status, not the goal.

A real example: ste-voice shipped on 2026-10-12 as slice 2 of ask-up-front. Its goal was plain replies, but nothing at `/ship` asked whether the replies were plain. Six weeks later they were still hard to read, and nobody had checked (goal-thread shape, "Today").

The board used to show each scenario next to its test at PR time. drop-board removed the board, and left the test table to this slice (D169).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes: `/ship` checks the points and writes the ticks, the PR body gets the table, and `/status` reads the ticks |
| One e2e test walks it         | yes: ship two slices of a scratch idea, tick each point, and see `/status` say the idea is done |
| Worth shipping alone          | yes: the next slice that ships says which points it met, and which slice still owes the rest |
| Fits (≤5 scenarios, ≤2 areas) | yes: 5 scenarios, in `skills/` and `scripts/` |

**Path:** full. `/ship` gains a new step, the PR body gains a table, and the shape gains a new Status.

## User story

As the person who runs zuko, I want `/ship` to tell me which of the idea's points this slice met, and prove it, so that I know whether the goal is closer.

## Flow

```mermaid
flowchart LR
    SP["/ship refund-csv"] -- "Completes 1, 2 from the slice table" --> P["points 1 and 2"]
    P -- "proof: test-e2e-refund-csv passes" --> U((User))
    U -- "confirms point 1, says no to point 2" --> SP
    SP -- "Met line under point 1, Owed line under point 2" --> SH["shape.md ## Goal"]
    SP -- "scenario, test, pass or fail, point" --> PR["PR body table"]
    SH -- "met and owed points" --> ST["/status: 1 of 3 met"]
```

`/ship` reads which points the slice completes, and shows the proof for each. The user confirms or rejects each tick. `/ship` writes the result under each point in the shape, and `/status` counts them.

## Acceptance criteria

```gherkin
Scenario: /ship proposes a tick with its proof, and the user confirms it
  Given refund-export/shape.md says refund-csv completes points 1 and 2, and vat-columns completes point 2
  When /ship refund-csv runs on 2026-12-10, and test-e2e-refund-csv passes
  Then /ship proposes "Point 1, Any month, is met: test-e2e-refund-csv exports March and gets all 41 refunds"
  And the user confirms it
  And point 1 in the shape gets "Met 2026-12-10 by refund-csv: test-e2e-refund-csv exports March and gets all 41 refunds."

Scenario: A point that two slices complete stays owed until both ship
  Given refund-csv and vat-columns both list point 2
  When /ship refund-csv runs, and vat-columns is not Shipped
  Then /ship asks nothing about point 2
  And point 2 gets "Owed by vat-columns."
  When /ship vat-columns runs later
  Then /ship proposes the tick for point 2

Scenario: The user says a point is not met
  When /ship refund-csv proposes point 1, and the user answers "no, a March file with 3 refunds is missing"
  Then point 1 stays owed, and /ship asks which slice owes it: vat-columns, or a new slice through /shape continue
  And the push still goes ahead

Scenario: The PR body shows each scenario with its test
  When /ship refund-csv writes the PR body
  Then it has a table with each scenario of refund-csv.md, its test, pass or fail, and the point it serves
  And a scenario that serves no point shows "—" in the point column

Scenario: The last slice ships, and the idea is done
  Given points 1 and 2 are met, and point 3 says "You judge this point"
  When /ship vat-columns ships the last slice in the table
  Then /ship asks the user whether point 3 is met
  When the user confirms it
  Then /ship says "refund-export is done", and the shape's Status becomes Done
  And /status shows "refund-export: 3 of 3 points met, done"
```

## Scope

**In:**

- `/ship` reads the Completes cell of the slice that it ships, and proposes a tick for each point with its proof, in plain words. The user confirms each tick (shape O10).
- A point is met only when every slice that lists it has shipped. Until then it says "Owed by" and the slices left (O2).
- A point that the user rejects stays owed. `/ship` asks which slice owes it now. The push goes ahead (O3).
- Each tick, owed line and "yours to judge" line goes right under its point in the shape's `## Goal` (O1). The goal line and the point text stay as they were locked.
- A point that only the user can judge says "Yours to judge, after the last slice", and is asked when the last slice ships (shape O37).
- The PR body gets a table: each scenario, its test, pass or fail, and the point it serves (shape O20, D169).
- When every point is met, `/ship` says that the idea is done, and the shape's Status becomes `Done` (O4).
- `/status` shows, for each idea with a goal, how many points are met, and which slice owes each of the rest.
- An old shape with no goal: `/ship` and `/status` say "Goal: none, older shape." and skip the points. The PR table still prints, with "—" in the point column.

**Out:**

- A Goal for the seven old shapes (shape O8).
- A goal check in `/release` and the helper stages (shape O30).
- A tick that `/ship` writes without the user (shape O10).
- A check that the proof is true. `/ship` names the test, and the user judges it.

## Interface

Three readers: the user answers each tick at `/ship`, the PR's reader sees the test table, and `/status` reads the lines under each point.

```mermaid
flowchart LR
    SH["shape.md: Completes column, ## Goal points"] -- "points this slice completes" --> SP["/ship, before the push"]
    SF["{slice}.md Test plan: Scenario, Test, Point"] -- "scenarios and their points" --> SP
    SP -- "Is point 1 met? Proof: ..." --> U((User))
    U -- "Yes, met / No, not met" --> SP
    SP -- "Met or Owed line under each point" --> SH
    SP -- "## Scenarios table" --> PR[PR body]
    SH -- "Met and Owed lines" --> ST["/status goal line"]
```

`/ship` reads the points from the shape, and the scenarios from the spec. It asks the user each tick, writes the answer under the point, and puts the table in the PR body. `/status` reads the lines under each point.

1. `/ship refund-csv` reads Completes `1, 2` in the shape.
2. vat-columns also lists point 2 and is not Shipped, so `/ship` asks only about point 1.
3. The user confirms point 1. `/ship` writes its Met line, and an Owed line under point 2.
4. The PR body gets the scenario table, and `/status` shows "1 of 3 points met".

**Like:** a stamp card at a coffee shop. Each visit adds a stamp, the card shows the empty boxes, and a full card means a free coffee.

**Where it stops:** a shop stamps the card without asking. Here each stamp waits for the user's yes.

### The lines under each point

Each point in the shape's `## Goal` gets one line under it, indented three spaces. `/ship` rewrites these lines at each ship. Nothing else in the Goal changes.

```markdown
Done when:

1. **Any month.** Finance picks a month and gets every refund in it.
   Met 2026-12-10 by refund-csv: test-e2e-refund-csv exports March and gets all 41 refunds.
2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.
   Owed by vat-columns.
3. **No engineer.** Finance does it alone, with no ticket.
   Yours to judge, after the last slice.
```

| Line | When |
| ---- | ---- |
| `Met {date} by {slice}: {proof}.` | The user confirmed the tick. |
| `Owed by {slice}, {slice}.` | A slice that lists the point has not shipped. |
| `Owed by {slice}. Not met at {slice} on {date}: {the user's reason}.` | The user said no, and named the slice that owes it now. |
| `Yours to judge, after the last slice.` | The point says "You judge this point", and slices are left. |

A shape with no lines yet has shipped nothing. `/status` works out the owed slices from the Completes column.

### The tick at `/ship`

The ticks are part of the stop before the push (cto-brief). Each one is a question in the question prompt:

```text
Your call
  1. Point 1, Any month: is it met?                fits Done when 1
     Proof: test-e2e-refund-csv exports March and gets all 41 refunds.
  2. Push feat/refund-csv?
```

The answers are "Yes, met (Recommended)" and "No, not met". A typed reply is the reason it is not met. After a no, `/ship` asks "Which slice owes point 1 now?", with each slice that is not Shipped, then "A new slice, through /shape continue".

### The PR body table

The spec's Test plan table gains a Point column, written at pause 3. A scenario that serves no point has `—`:

```markdown
| Scenario | Test | Command | Point |
| --- | --- | --- | --- |
| 1. Export November | test-e2e-refund-csv.sh | run.sh test-e2e-refund-csv | 1 |
| 2. A month with no refunds | test-refund-csv.sh | run.sh test-refund-csv | — |
```

The PR body gets a `## Scenarios` section after `## Review`:

```markdown
## Scenarios

| Scenario | Test | Result | Point |
| --- | --- | --- | --- |
| 1. Export November | test-e2e-refund-csv.sh | pass | 1 |
| 2. A month with no refunds | test-refund-csv.sh | pass | — |
```

An old spec with no Point column shows `—` in each row.

### The `/status` goal line

Under each idea's header, `/status` prints the goal count, then one line for each point:

```text
IDEA: refund export                       docs/specs/refund-export/shape.md
  goal: 1 of 3 points met
    1  Any month               met by refund-csv
    2  Opens in a spreadsheet  owed by vat-columns
    3  No engineer             yours to judge
```

When every point is met, the count line says `goal: 3 of 3 points met, done`. An old shape with no goal says `goal: none, older shape`.

### The idea is done

When the last point is met, the stop after the push says `refund-export is done: all 3 points are met.` The shape's Status line becomes `**Status:** Done`.

## Technical plan

### Approach

`goal.py`, from idea-goal, gains a `points` command that works out each point's state from the shape and the slice specs. `/ship` and `/status` call it, so the "owed until every slice ships" rule lives in code, not in prompt text. `pr_body.py render` adds the Scenarios table from the spec's Test plan. Claude writes the lines under each point after the user answers.

Relies on: the Stop hooks judge only the docs this work touched (D35), every unknown is asked in the question prompt (D39), `/ship` builds the PR body from the spec (D46, in part), one `pr_body.py` reads the spec for the gate and the body (D50), the goal check on new docs and the Completes format (D183, D185), cto-brief's stops (D186), and the entries drafted below (D190, D191).

```mermaid
flowchart TB
    SH["shape.md: ## Goal, slice table"] -- "points, Completes, Met lines" --> GP["goal.py points"]
    SS["each {slice}.md Status"] -- "Shipped or not" --> GP
    GP -- "point, state, slices" --> SHIP["/ship, before the push"]
    GP -- "point, state, slices" --> ST["/status"]
    SHIP -- "tick questions" --> U((User))
    SHIP -- "Met and Owed lines, Status Done" --> SH
    TP["{slice}.md Test plan with Point"] -- "scenario, test, point" --> PB["pr_body.py render"]
    PB -- "## Scenarios after ## Review" --> PR[PR body]
```

`goal.py points` reads the shape and each slice's Status, and prints the state of each point. `/ship` asks the ticks and writes the answers into the shape. `pr_body.py` builds the table from the spec.

```mermaid
sequenceDiagram
    participant C as Claude in /ship
    participant G as goal.py points
    participant U as User
    participant F as refund-export/shape.md
    participant P as pr_body.py render
    C->>G: points docs/specs/refund-export/shape.md --shipping refund-csv
    G-->>C: "1 ask refund-csv", "2 owed vat-columns", "3 judge"
    C->>U: Is point 1 met? Proof: test-e2e-refund-csv
    U-->>C: Yes, met
    C->>F: Met line under 1, Owed line under 2, judge line under 3
    C->>P: render docs/specs/refund-csv.md
    P-->>C: Your call, Review, Scenarios
    C->>U: Push feat/refund-csv?
```

1. `/ship refund-csv` runs `goal.py points` with `--shipping refund-csv`, which counts refund-csv as shipped.
2. Point 1 has every slice shipped, so its state is `ask`. Point 2 waits on vat-columns.
3. Claude asks the tick for point 1, with the proof from the Test plan.
4. The user says yes. Claude writes the three lines into the shape, in the refresh before the push.
5. `pr_body.py render` prints the body with its new Scenarios table, and `/ship` asks to push.

**Like:** a teacher's mark book. The book works out who still owes homework, and the teacher only writes in the marks.

**Where it stops:** a teacher marks alone. Here the user gives each mark, and `/ship` writes it in.

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/lib/goal.py` | A `points <shape> [--shipping <slice>]` command. For each point it prints `point TAB name TAB state TAB slices`, where state is `met`, `owed`, `ask` or `judge`. A point is `ask` when every slice that lists it is Shipped, or is the one being shipped, and it has no Met line. A point that says "You judge this point" is `judge` until no slice is left, then `ask`. The Goal check from idea-goal skips the indented lines under a point. | Scenarios 1, 2, 5 |
| `plugins/zuko/scripts/lib/pr_body.py:143` | `render` adds `## Scenarios` after `## Review`: one row for each Test plan row, with Scenario, Test, Result and Point. Result is `pass`, because the ship gate stops on a red test. A test that a choice made without you (a Decided alone row) leaves red, passed as `--red <test>`, shows `fail, as on the base branch`. An old spec with no Point column shows `—`. | Scenario 4 |
| `plugins/zuko/skills/ship/SKILL.md:41` | The refresh runs `goal.py points`, asks each `ask` point in the stop before the push, and writes the lines under each point. It asks which slice owes a point after a no. When no point is left, it sets the shape's Status to `Done`. | Scenarios 1 to 3, 5 |
| `plugins/zuko/skills/ship/SKILL.md:142`, `:150` | "Do not list the scenarios" goes. The 300-word count runs from `## Review` to the end, and leaves out the Scenarios table (O6). | Scenario 4 |
| `plugins/zuko/skills/ship/SKILL.md:242` | The last stop says that the idea is done, when it is. | Scenario 5 |
| `plugins/zuko/skills/status/SKILL.md:34` | Print the goal line and one line for each point under each idea, from `goal.py points`. | Scenario 5 |
| `plugins/zuko/skills/spec/references/spec-template.md:154` | The Test plan table gains a Point column. | Scenario 4 |
| `plugins/zuko/scripts/check-open-items.sh:60` | A shape at `Done` with an Open row fails, as a `Shaped` one does. | Scenario 5 |
| `plugins/zuko/scripts/tests/test-goal-check.sh` | New. `goal.py points` for each state, `pr_body.py render` with and without a Point column, `--red`, and a `Done` shape with an Open row. | Scenarios 1 to 5 |
| `plugins/zuko/scripts/tests/test-e2e-goal-check.sh` | New e2e test. | All |
| `plugins/zuko/scripts/tests/test-pr-body.sh` | Its expected render output gains the Scenarios section. | Keeps the suite green |
| `plugins/zuko/scripts/tests/test-decision-pr.sh` | Its checks of the `/ship` PR text follow the new PR body rule (D191): Scenarios with Your call and Review, no "Do not list the scenarios", and the count that leaves out the table rows (O10). | Keeps the suite green |
| `plugins/zuko/scripts/tests/test-e2e-utf8-stdio.sh`, `fixtures/utf8-stdio/pr-body-main.txt` | The saved PR body gains the Scenarios section, and the line count goes from 13 to 21 (O10). | Keeps the suite green |

Reusing: `pr_body.sections`, `pr_body.FENCE` and `CELL` to read the Test plan table. idea-goal's section walk and Completes parse in `goal.py`. `stop_scope.MARKER` to read each slice's Status line. In the tests: `run.sh`'s `expect_exit`, `expect_match` and `expect_no_match`.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `goal.py points` | Scenarios 2 and 5: "owed until every slice ships" and "ask the user's own point last" are rules over many files. In prompt text they would drift, and two stages need the same answer. |
| The Scenarios table in `render` | Scenario 4, and the user's shape answer that asks for the table (shape O20). `render` already builds the parts of the body that come from the spec (D50). |
| `--red` | Scenario 4 says pass or fail. The only way a red test reaches the PR is a choice made without you (Decided alone, `skills/ship/SKILL.md:117`). |
| Status `Done` | Scenario 5, and the user's answer on what marks an idea as done (O4). |

No config option, no new dependency, no new hook.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One `goal.py points` call at each `/ship` and each `/status`. It reads one shape and one spec for each slice, about 10 files. |
| **Breaks first**     | Nothing at 10 times the slices. 100 small files read in well under a second. |
| **Security surface** | `goal.py` reads docs under `docs/specs/`, by the slice names in the shape's table. A slice name with `/` or `..` is skipped, so it never reads outside `docs/specs/`. It runs no command from a doc. It stores nothing. |
| **Proof it works**   | A `Met ... by ...` line in a shape after a real `/ship`, and `goal: 1 of 3 points met` from `/status`. |
| **Rollout**          | Ships in the next zuko release, with no flag. Rollback: revert the commit. A shape with Met lines still reads as plain text. |

### Test plan

Each script test runs on fixture docs in a scratch folder. `/ship` and `/status` print from the script's output, so the rules are tested in the script.

| Scenario | Test | Command | Point |
| -------- | ---- | ------- | ----- |
| 1. A tick is proposed and confirmed | `test-goal-check.sh`: point 1 is `ask` with `--shipping refund-csv`, and `met` once it has a Met line | `bash plugins/zuko/scripts/tests/run.sh test-goal-check` | 2 |
| 2. A shared point waits for both slices | `test-goal-check.sh`: point 2 is `owed vat-columns` until vat-columns is Shipped | same | 2 |
| 3. The user says not met | `test-goal-check.sh`: a point with an Owed line and a "Not met at" reason stays `owed`; `ship/SKILL.md` asks which slice owes it | same | 2 |
| 4. The PR table | `test-goal-check.sh`: `render` prints `## Scenarios` after `## Review`, with `—` for an old spec, and `fail, as on the base branch` for `--red` | same | 2 |
| 5. The idea is done | `test-goal-check.sh`: the judge point turns `ask` when no slice is left; a `Done` shape with an Open row fails `check-open-items.sh` | same | 2 |
| What Claude asks at a real `/ship` | by hand, at the next real `/ship` | — | 2 |

**E2E:** `test-e2e-goal-check.sh`. In a scratch repo with `refund-export/shape.md`, `refund-csv.md` at Built and `vat-columns.md` at Refined, it runs `goal.py points --shipping refund-csv` and expects point 1 `ask` and point 2 `owed`. It writes the Met line and sets refund-csv to Shipped. It then runs `points --shipping vat-columns`, and expects point 2 and point 3 `ask`. It writes both Met lines, and expects every point `met`. It renders the PR body and expects the Scenarios table. Run it with `bash plugins/zuko/scripts/tests/run.sh test-e2e-goal-check`.

The whole suite: `bash plugins/zuko/scripts/tests/run.sh`.

### Chunks

`Single chunk`: the build does not split. The `/ship` and `/status` text and both scripts share the state names.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| Claude writes a Met line that the user did not confirm. | The tick is a question in the question prompt, and the Met line names the date and the proof. `/review` reads the diff of the shape. |
| A slice is renamed in the shape, but its spec keeps the old name. `goal.py` then finds no spec. | `points` prints `owed` with the name it could not find. `/status` shows it. |
| The PR body grows past one screen, because the table is not counted. | Each row is one scenario, and a slice has five or fewer (the slice test). |
| `goal.py` and the Completes format come from idea-goal, which is not built yet. | This branch starts from `feat/story-flow`, and builds after the four slices before it merge. |
| The numbers of the two decisions below assume that the slices before it record their entries first (D190, D191). | `/build` takes the next free numbers, and edits the spec to match. |

### Decisions to record

Recorded as D190 and D191.

## Review

2026-11-30 · 2 raw findings, 0 survived. Clean.

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | Where does a confirmed tick get written? | question | spec p1 | user | Resolved | Right under its point, in the shape's `## Goal`. 2026-11-28 |
| O2  | A point that two slices complete: is it met when the first one ships? | question | spec p1 | user | Resolved | No. It stays owed until every slice that lists it has shipped. 2026-11-28 |
| O3  | The user says a proposed point is not met. What happens? | question | spec p1 | user | Resolved | The point stays owed. `/ship` asks which slice owes it now, and the ship goes ahead. 2026-11-28 |
| O4  | What marks an idea as done? | question | spec p1 | user | Resolved | `/ship` says so, and sets the shape's Status to `Done`. The checks learn the new Status. 2026-11-28 |
| O5  | Where does a spec say which point each scenario serves? | question | spec p2 | user | Resolved | A Point column in the spec's Test plan table, written at pause 3. 2026-11-28 |
| O6  | The Scenarios table goes against the earlier PR body rule, which left the scenario list out and capped the body at 300 words (D46). What happens? | question | spec p3 | user | Resolved | Replace that part of the earlier rule (D46). The table goes after Review, and the 300-word count leaves it out. 2026-11-28 |
| O7  | The plan said that each Scenarios row has Result `pass`. A Test plan row with no command, such as "by hand, at the next real `/ship`", has no test that passed. | flag | build | user | Decided alone | Chose: a row whose Command cell is empty or a dash shows `by hand`. Other: `pass` on every row that `--red` does not name. Undo: in `pr_body.result`, remove the `by hand` branch. 2026-11-30 |
| O8  | The plan did not say what happens to a point that no slice lists in its Completes cell. | flag | build | user | Decided alone | Chose: the point waits for every slice in the table, and it is owed until the last one ships. Other: the point is `ask` at the first ship. Undo: in `goal.points`, remove `or list(every)`. 2026-11-30 |
| O9  | The plan did not say what the Scenarios part shows for a spec with no Test plan table. | flag | build | user | Decided alone | Chose: `## Scenarios` with the line "The spec has no Test plan table." Other: no Scenarios part at all. Undo: in `pr_body.render`, add the part only when the plan has rows, and put back the old expected text in `test-pr-body.sh`. 2026-11-30 |
| O10 | Three test files that the plan did not name held the old PR body: `test-decision-pr.sh`, `test-e2e-utf8-stdio.sh` and `fixtures/utf8-stdio/pr-body-main.txt`. | flag | build | user | Decided alone | Chose: change them to the new PR body rule (D191). Other: keep the old rule's text (D46), which the new rule replaces. Undo: git revert bbbddaa, which also removes the Scenarios table. 2026-11-30 |
| O11 | The plan did not say how a no that names "A new slice, through /shape continue" is written. A line that says "a new slice" names no spec, so the point would never leave `owed`. | flag | build | user | Decided alone | Chose: `/ship` asks the new slice's name as plain text, and writes that name in the Owed line. Other: write "a new slice", and fix the line by hand later. Undo: edit the new-slice sentence in `skills/ship/SKILL.md` › "The goal ticks". 2026-11-30 |
| O12 | `test-e2e-chrome-lookup`, `test-e2e-node-lookup` and `test-e2e-rendered-drift` fail. This machine has no Node, and they fail the same way on main. | flag | build | user | Decided alone | Chose: leave them red. Other: install Node and run them again. Undo: run the suite on a machine with Node before `/ship`. 2026-11-30 |

## Glossary

- **tick** — the user's yes that a Done when point is met, written under the point with its date, slice and proof.
- **Done when** — a checkable point that says the goal is met, written from the user's own answer.
- **Completes column** — the column of a shape's slice table that names the points each slice completes.
- **proof** — the test or the result that shows a point is met, such as "test-e2e-refund-csv passes".
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
