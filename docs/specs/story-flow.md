# story-flow

**Version:** v1 · **Status:** Draft · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** `cto-brief` — the stops whose Where we are holds the story; `plain-words` — the after-save check that this slice extends

A hard idea is told as one real example, walked step by step, then one analogy and where it stops working. A check right after each save fails a new Interface or Approach section that has no numbered steps or no analogy.

## Brief

_Updated 2026-11-28 by /spec story-flow pause 2._

**Where we are**

- Pause 2 is written: the four parts of a story, and the check's messages.
- 4 questions answered, 0 open.

**Your call**

- Approve pause 2. Fits Done when 4.

**Next:** pause 3, the technical plan.

## Goal

**Locked:** 2026-11-26, by the user after the read-back. Copied from the shape.

You keep each idea's goal in sight from `/shape` to `/ship`, and you understand every zuko reply well enough to decide.

Done when:

1. **Goal shown everywhere.** Each reply from `/shape` to `/ship`, and the top of each shape and spec, shows the goal line and its points.
2. **Goal checked at ship.** `/ship` and `/status` say which points are met, and which slice still owes each one.
3. **Plain words in files.** The word check passes on each shape and spec: no zuko label used alone, no listed metaphor and no listed hard word.
4. **You follow a real idea.** On the next real idea, you read each reply to the end and can say what it decided, with no re-explaining. You judge this point. _This slice completes it._

## Problem

zuko explains how parts fit together in prose and parts lists, and the user cannot picture them. The Approach in `docs/specs/plain-words.md` describes the after-save hook in four sentences, with no numbered steps and no analogy. Nothing asks for either.

A real example: on 2026-11-28, at pause 3 of idea-goal, Claude asked what the goal check does with "no base branch", in the words of the code. The user answered "what are we talking about here, you're not making sense". The same question, retold as a repo whose main branch is called `develop`, got an answer at once.

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes: the voice rule tells Claude how to tell a story, and the after-save check tests the doc |
| One e2e test walks it         | yes: save a new spec whose Approach has no steps, read the message, add the steps and the analogy, save again, see no message |
| Worth shipping alone          | yes: the next spec that Claude writes explains its design with a real example and an analogy |
| Fits (≤5 scenarios, ≤2 areas) | yes: 5 scenarios, in `references/` and `scripts/` |

**Path:** full. The slice adds a rule that every stage follows, and a new check.

## User story

As the person who runs zuko, I want each hard explanation told as one real example, step by step, with an analogy, so that I can picture how the parts work.

## Flow

```mermaid
flowchart LR
    C[Claude] -- "Write docs/specs/refund-csv.md, Approach with prose only" --> H[after-save check]
    H -- "Approach has no numbered steps" --> C
    C -- "adds 1. 2. 3. steps and the analogy" --> H
    H -- "no message" --> U((User))
    C -- "stop that explains a flow" --> R["reply: example, steps, analogy, where it stops"]
    R --> U
```

Claude saves a spec, and the check tells it what the Approach lacks. Claude adds the steps and the analogy, and saves again. At a stop that explains a flow, the reply tells the same kind of story.

## Acceptance criteria

```gherkin
Scenario: An Approach with no numbered steps is caught after the save
  Given docs/specs/refund-csv.md is new on this branch
  When Claude saves it with an Approach that describes the export in prose only
  Then the check tells Claude: the Approach has no numbered steps
  And Claude adds "1. Aisha picks November." and the steps after it, before the turn ends

Scenario: A story needs the analogy and where it stops working
  Given the Interface of docs/specs/refund-csv.md has 4 numbered steps
  When it has no analogy
  Then the check tells Claude: the Interface has no analogy
  When it has the analogy "like a bank statement for one month" but no line on where it stops working
  Then the check tells Claude: the analogy does not say where it stops working

Scenario: A full story passes
  Given the Approach walks Aisha's export of November 2026 in 4 numbered steps
  And it has the analogy and one line on where it stops working
  When Claude saves docs/specs/refund-csv.md
  Then the check prints nothing

Scenario: A stop that explains a flow tells it as a story
  Given /spec refund-csv stops at pause 3
  When Where we are explains how the export reaches the spreadsheet
  Then it walks one real example in numbered steps that match the ASCII diagram
  And it ends with one analogy, and one line on where it stops working
  When the user asks "is the CSV in UTF-8?"
  Then the answer is one line, with no story and no analogy

Scenario: Old docs and bug fixes
  Given docs/specs/rm-forms.md is on the base branch with a prose-only Approach
  When /spec continue rm-forms saves it
  Then the check says nothing about its Approach
  When /spec fix-vat-rounding writes a new bug-fix spec on the short route
  Then its Approach still needs numbered steps and an analogy
```

## Scope

**In:**

- A story rule in `references/voice.md`: one real example with real names and dates, numbered steps that match a diagram, one analogy from ordinary life, and one line on where the analogy stops working (shape O15, O36).
- When a story is used: when Claude explains how parts fit together, a flow, or a sequence of steps. A one-line answer or a yes or no gets neither (shape O34).
- Where it is used: spec Interface and Approach sections, the shape's Today, the Where we are part of a stop, and any reply from `/shape` to `/ship` (shape O16).
- A check right after each save: a new Interface or Approach section with no numbered list of two or more steps, no analogy, or no line on where it stops working fails (shape O35).
- The check tests that the steps exist, not that each one matches the diagram (O1).
- The check reads only docs that are new on this branch (O2).
- Every new Interface and Approach, bug fixes on the short route too (O3).

**Out:**

- A check on terminal replies. A script cannot see a reply (shape "Not doing").
- A check on the shape's Today. The shape checks only Interface and Approach (shape O35).
- A check that step 2 matches arrow 2 of the diagram (O1).
- A before-and-after storyboard as the story (shape "Not doing").

## Interface

Two readers use a story: the user reads it in a doc and at a stop, and the check reads it in a new doc.

```mermaid
flowchart LR
    V["voice.md ## Stories"] -- "the four parts of a story" --> C[Claude]
    C -- "writes ## Interface or ### Approach" --> D["new {slice}.md"]
    D -- "the saved doc" --> K["after-save check, and the Stop hook"]
    K -- "one line for each missing part" --> C
    C -- "a stop that explains a flow" --> R["Where we are: example, steps, Like, Where it stops"]
```

Claude reads the story rule in `voice.md` and writes the section. The check reads the saved doc and names each part that is missing. A stop tells its story with the same labels.

**Like:** a recipe card with four boxes: ingredients, steps, what it tastes like, and what not to swap. A blank box is easy to spot.

**Where it stops:** a cook can tell whether a box is filled well. The check sees only that each box is filled.

### A story in a doc

```markdown
### Approach

The export reads one month of refunds and writes one CSV file.

1. Aisha picks November 2026.
2. The export reads the 41 refunds.
3. It writes refunds-2026-11.csv.
4. Aisha opens it in Excel.

**Like:** a bank statement for one month, printed when you ask for it.

**Where it stops:** a statement is fixed once printed. This file is made fresh each time, so a late refund shows up.
```

The four parts, in this order:

1. **One real example:** real names, real dates, real numbers, as the scenarios use them.
2. **Numbered steps:** a numbered list of two or more steps, outside code. Each step matches a box or an arrow in the section's diagram.
3. **`**Like:**`** one analogy from ordinary life, on one line.
4. **`**Where it stops:**`** one line on where the analogy stops working.

The check reads each `## Interface` section, up to the next `## ` heading, and each `### Approach` section, up to the next `### ` or `## ` heading. One story anywhere in the section is enough. A doc with no such section yet gets no message.

### A story at a stop

Under Where we are, after the one-line changes, a stop that explains a flow prints the same parts:

```text
Where we are
  - Pause 3 of refund-csv is written.

  Aisha ──picks Nov──► export ──41 refunds──► refunds-2026-11.csv ──► Excel

  1. Aisha picks November 2026.
  2. The export reads the 41 refunds.
  3. It writes refunds-2026-11.csv.
  4. Aisha opens it in Excel.

  Like: a bank statement for one month, printed when you ask for it.
  Where it stops: this file is made fresh each time, so a late refund shows up.
```

A one-line answer, or a yes or no, gets no story.

### The check's messages

Right after a save, the check prints this on stderr and exits 2:

```text
Story check: docs/specs/refund-csv.md
- ### Approach has no numbered steps. Walk one real example as 1. 2. 3.
- ### Approach has no **Like:** line. Add one analogy from ordinary life.
- ## Interface has no **Where it stops:** line. Say in one line where the analogy stops working.
Fix these now. The check reads only docs that are new on this branch.
```

The Stop hook adds the same findings to its "Spec gate check failed:" list, as `- docs/specs/refund-csv.md ### Approach has no numbered steps. ...`. A doc that is already on the base branch gets no message.

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | How much does the check test: that numbered steps exist, or that each step number is on a diagram arrow? | question | spec p1 | user | Resolved | That the steps exist, with the analogy. Matching the diagram stays Claude's job, and `/review` reads it. 2026-11-28 |
| O2  | Which docs does the check read? | question | spec p1 | user | Resolved | Only docs that are new on this branch, as the goal and brief checks do. 2026-11-28 |
| O3  | Does a bug fix on the short route (light path) need a story in its Approach? | question | spec p1 | user | Resolved | Yes. Every new Interface and Approach gets steps and an analogy. A small fix gets a small story. 2026-11-28 |
| O4  | How is the analogy marked, so that the check can find it? | question | spec p2 | user | Resolved | Two bold labels, `**Like:**` and `**Where it stops:**`, in docs and at stops. 2026-11-28 |

## Glossary

- **story** — one real example walked in numbered steps, then one analogy from ordinary life, and one line on where the analogy stops working.
- **analogy** — a thing from ordinary life that works like the design, such as a passport office for a check that reads only new passports.
- **stop** — a reply where a stage hands back to the user: a `/spec` pause, or the last reply of a stage.
- **after-save check** — a script that Claude Code runs right after Claude writes or edits a file (a PostToolUse hook).
- **Done when** — a checkable point that says the goal is met, written from the user's own answer.
- **base branch** — the branch that this work will merge into, usually `main`. "Old" means a doc that is already there.
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
