# goal-check

**Version:** v1 · **Status:** Draft · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** `idea-goal` — the Done when points and the Completes column; `cto-brief` — the stop layout of `/ship` and `/status`

`/ship` checks each Done when point against what has shipped, and asks the user to confirm each tick. The PR body shows each scenario with its test and the point it serves, and `/status` shows how many points are met.

## Brief

_Updated 2026-11-28 by /spec goal-check pause 1._

**Where we are**

- Pause 1 is written: 5 scenarios, and the slice test passes.
- 4 questions answered, 0 open.

**Your call**

- Approve pause 1. Fits Done when 2.

**Next:** pause 2, the exact text of a tick, the PR table and the `/status` line.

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

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | Where does a confirmed tick get written? | question | spec p1 | user | Resolved | Right under its point, in the shape's `## Goal`. 2026-11-28 |
| O2  | A point that two slices complete: is it met when the first one ships? | question | spec p1 | user | Resolved | No. It stays owed until every slice that lists it has shipped. 2026-11-28 |
| O3  | The user says a proposed point is not met. What happens? | question | spec p1 | user | Resolved | The point stays owed. `/ship` asks which slice owes it now, and the ship goes ahead. 2026-11-28 |
| O4  | What marks an idea as done? | question | spec p1 | user | Resolved | `/ship` says so, and sets the shape's Status to `Done`. The checks learn the new Status. 2026-11-28 |

## Glossary

- **tick** — the user's yes that a Done when point is met, written under the point with its date, slice and proof.
- **Done when** — a checkable point that says the goal is met, written from the user's own answer.
- **Completes column** — the column of a shape's slice table that names the points each slice completes.
- **proof** — the test or the result that shows a point is met, such as "test-e2e-refund-csv passes".
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
