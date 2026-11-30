# story-flow

**Version:** v1 · **Status:** Built · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** `cto-brief` — the stops whose Where we are holds the story; `plain-words` — the after-save check that this slice extends

A hard idea is told as one real example, walked step by step, then one analogy and where it stops working. A check right after each save fails a new Interface or Approach section that has no numbered steps or no analogy.

## Brief

_Updated 2026-11-30 by /build story-flow._

**Where we are**

- Built on `feat/story-flow`: `goal.py story`, the Story check block in `check-words.sh`, the Stop hook findings, and `## Stories` in `voice.md`.
- 52 unit checks and 10 end-to-end checks pass. The three Node tests fail, as on `main`.

**Your call**

- `## Stories` sits after `## Visuals over prose`, not before `## Tone` (O5). Undo: move the section, and change both order tests.
- `idea-goal.md` and `cto-brief.md` got stories, so the Stop hook passes on this branch (O6). Undo: revert the commit that adds the stories.
- The three Node tests stay red (O7). Undo: nothing to undo; run them on a computer with Node.

**Next:** `/review story-flow`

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

## Technical plan

### Approach

A new `## Stories` section in `references/voice.md` holds the four parts and when to use them. Every stage already reads `voice.md`, so no skill needs a new pointer for the rule. `goal.py`, from idea-goal, gains a `story` command. plain-words' after-save hook, `check-words.sh`, runs it after each save, and the Stop hook runs it with the goal and brief checks.

Relies on: the Stop hooks judge only the docs this work touched (D35), terminal diagrams are in ASCII (D23), a word check reads each save and runs again at Stop (D178), idea-goal's checks judge only new docs (D183), cto-brief's four parts at each stop (D186), and the entries drafted below (D188, D189).

```mermaid
flowchart TB
    V["references/voice.md ## Stories"] -- "four parts, when to use" --> SK["every stage, through voice.md"]
    T["spec-template.md and shape/SKILL.md"] -- "example story in Interface, Approach, Today" --> SK
    subgraph hooks["hooks.json"]
        P["PostToolUse Write|Edit|MultiEdit"]
        S["Stop"]
    end
    P -- "tool JSON" --> CW["check-words.sh"]
    S -- "Stop JSON" --> VG["verify-gates.sh"]
    CW -- "project, file" --> GS["goal.py story"]
    VG -- "project, touched docs" --> GC["goal.py check: goal, brief, story"]
    GS -- "new doc? base_commit" --> SS["lib/stop_scope.py"]
```

`voice.md` holds the rule, and the templates show it. After each save, `check-words.sh` calls `goal.py story`. At Stop, `goal.py check` adds the story findings to the goal and brief findings.

```mermaid
sequenceDiagram
    participant C as Claude
    participant CC as Claude Code
    participant H as check-words.sh
    participant W as words.py
    participant G as goal.py story
    C->>CC: Write docs/specs/refund-csv.md
    CC->>H: PostToolUse JSON with file_path
    H->>W: check <project> <file>
    W-->>H: no word finding
    H->>G: story <project> <file>
    G-->>H: "### Approach has no **Like:** line..."
    H-->>CC: "Story check:" block on stderr, exit 2
    CC-->>C: the message, in the same turn
    C->>CC: Edit: add the Like and Where it stops lines
```

1. Claude writes the new spec `refund-csv.md`.
2. Claude Code runs `check-words.sh`, which runs the word check first. It finds no hard word.
3. The hook then runs `goal.py story` on the same file. The doc is new, so it reads the Approach and finds no `**Like:**` line.
4. The hook prints the "Story check:" block and exits 2.
5. Claude reads the message in the same turn and adds the two lines.

**Like:** a spell checker and a form checker that sit at the same desk. Each saved page goes past both, and each one writes its own notes on it.

**Where it stops:** the two checkers do not share a rule book. The word check reads only the added lines. The story check reads whole sections, and only in new docs.

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/references/voice.md:178` | A new `## Stories` section after `## Visuals over prose`: the four parts, the labels, when a story is used and when it is not, word for word from the Interface section. | Scenarios 1 to 4 |
| `plugins/zuko/references/brief.md` (cto-brief) | Where we are: a stop that explains a flow ends its details with a story, as `voice.md` says. | Scenario 4 |
| `plugins/zuko/skills/spec/references/spec-template.md` | The `## Interface` and `### Approach` examples show numbered steps and the two labels. | Scenarios 1 to 3 |
| `plugins/zuko/skills/shape/SKILL.md:131` | The `## Today` part of the template asks for a story with the context diagram. It stays a prompt rule (shape O35). | Scenario 4 |
| `plugins/zuko/scripts/lib/goal.py` | A `story <project> <path>...` command. For each new doc, it finds each `## Interface` and `### Approach` section and prints a finding for each missing part: a numbered list of two or more items outside code, a `**Like:**` line, and a `**Where it stops:**` line after it. `check` also prints these findings, so the Stop hook gets them. | Scenarios 1 to 3, 5 |
| `plugins/zuko/scripts/check-words.sh` (plain-words) | After the word check, run `goal.py story` on the file. Print its findings as a "Story check:" block, as the Interface section shows. A file that is not a zuko doc exits 0, as today. | Scenarios 1, 2 |
| `plugins/zuko/scripts/tests/test-story.sh` | New unit tests for `goal.py story`, and a check that `voice.md` has the `## Stories` section with both labels. | Scenarios 1 to 5 |
| `plugins/zuko/scripts/tests/test-e2e-story-flow.sh` | New e2e test. | All |
| The test fixtures that idea-goal and cto-brief give a Goal and a Brief | A fixture with an `## Interface` or `### Approach` also gets the steps and the two labels. | Keeps the suite green |

Reusing: `goal.py`'s new-doc test and section walk from idea-goal and cto-brief. `fence.closes` to skip code blocks. `check-words.sh`'s file-path read and its stderr block (`scripts/check-words.sh:7`). In the tests: `run.sh`'s `expect_exit`, `expect_match` and `expect_no_match`, and the `new_repo` and `g` helpers from `test-stop-scope.sh:10`.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `## Stories` in `voice.md` | Scenario 4: every stage writes stories, and every stage already reads `voice.md`. A new file would need a pointer in each skill. |
| `goal.py story` | Scenarios 1 to 3. `words.py` reads added lines, word by word. A story is a whole section in a new doc, which is what `goal.py` already reads. |
| The call in `check-words.sh` | Scenario 1: the shape asks for the check right after the save (shape O35). It is the after-save hook that already exists. |

No new hook, no config option, no new dependency.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One more `python3` and one `git cat-file` after each save of a doc under `docs/specs/`. About 20 saves in one `/spec` run. |
| **Breaks first**     | Nothing at 10 times the saves. The check reads one file and makes one git call. |
| **Security surface** | None new. `goal.py` reads the path that the hook already reads, under `docs/specs/`, and gives it to git after `<base>:`. |
| **Proof it works**   | "Story check: docs/specs/..." in the transcript after a save of a new Approach with no steps. |
| **Rollout**          | Ships in the next zuko release, with no flag. Rollback: remove the `goal.py story` call from `check-words.sh`, or revert the commit. |

### Test plan

Each test runs in a scratch git repo with a `main` branch and a work branch, because the verdict depends on what is on the base branch.

| Scenario | Test | Command |
| -------- | ---- | ------- |
| 1. No numbered steps | `test-story.sh`: an Approach in prose fails; a list with one item fails; a numbered list inside a code block does not count | `bash plugins/zuko/scripts/tests/run.sh test-story` |
| 2. No analogy, or no limit | `test-story.sh`: no `**Like:**` fails; `**Like:**` with no `**Where it stops:**` fails; the labels inside a code block do not count | same |
| 3. A full story passes | `test-story.sh`: steps and both labels print nothing; one story in a `## Interface` with three `###` parts is enough | same |
| 4. A stop tells a story | `test-story.sh`: `voice.md` has `## Stories` with both labels and the one-line-answer rule; `brief.md` points to it | same |
| 5. Old docs and bug fixes | `test-story.sh`: an old spec with a prose Approach passes; a new light-path bug spec with a prose Approach fails; a doc with no Approach yet passes | same |
| What Claude writes in a real story | by hand, at the next real `/spec` pause 3 | — |

**E2E:** `test-e2e-story-flow.sh`. In a scratch repo, it pipes a real PostToolUse JSON for a new `docs/specs/refund-csv.md` to `check-words.sh`. The Approach describes the export in prose. It expects exit 2 and "Story check:" with the missing steps line. It rewrites the Approach with Aisha's four steps and the two labels, runs the hook again, and expects exit 0 and no output. Run it with `bash plugins/zuko/scripts/tests/run.sh test-e2e-story-flow`.

The whole suite: `bash plugins/zuko/scripts/tests/run.sh`.

### Chunks

`Single chunk`: the build does not split. The hook and the Stop hook both read the output of `goal.py story`.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| The after-save check fires while Claude is still writing a section, and nags at each save. | A section with no steps yet gets the message once for each save. Claude usually writes an Approach in one save. The message names what is missing. |
| A forced analogy on a small bug fix reads as filler (O3). | `voice.md` says a small fix gets a small story: two steps and one short analogy. `/review` reads it. |
| The check sees that the parts are there, not that they are good. | The user judges Done when 4 on the next real idea. |
| This plan edits `check-words.sh`, which plain-words has not merged yet, and `goal.py` and `brief.md`, which idea-goal and cto-brief have not built yet. | This branch starts from `feat/cto-brief`, and builds after the three slices before it merge. |
| The numbers of the two decisions below assume that the slices before it record their entries first (D188, D189). | `/build` takes the next free numbers, and edits the spec to match. |

### Decisions to record

Recorded as D188 and D189.

## Review

2026-11-30 · 0 raw findings, 0 survived. Clean.

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | How much does the check test: that numbered steps exist, or that each step number is on a diagram arrow? | question | spec p1 | user | Resolved | That the steps exist, with the analogy. Matching the diagram stays Claude's job, and `/review` reads it. 2026-11-28 |
| O2  | Which docs does the check read? | question | spec p1 | user | Resolved | Only docs that are new on this branch, as the goal and brief checks do. 2026-11-28 |
| O3  | Does a bug fix on the short route (light path) need a story in its Approach? | question | spec p1 | user | Resolved | Yes. Every new Interface and Approach gets steps and an analogy. A small fix gets a small story. 2026-11-28 |
| O4  | How is the analogy marked, so that the check can find it? | question | spec p2 | user | Resolved | Two bold labels, `**Like:**` and `**Where it stops:**`, in docs and at stops. 2026-11-28 |
| O5  | The Changes table put `## Stories` in `voice.md` right before `## Tone`. `test-ste-voice.sh` needs the Keep list right before `## Tone`. | flag | build | user | Decided alone | Chose: put `## Stories` right after `## Visuals over prose`, which is about diagrams too. Other: put it before `## Tone`, and change the order test in `test-ste-voice.sh`. Undo: move the section, and change both order tests. 2026-11-30 |
| O6  | `idea-goal.md` and `cto-brief.md` are not on main yet, so the story check reads them as new, and the Stop hook failed on this branch. The plan did not name them. | flag | build | user | Decided alone | Chose: add a story to the Interface of each, and turn each "Think of" paragraph in the Approach into a Like line and a Where it stops line. Other: leave the Stop hook red on this branch until both slices merge to main. Undo: revert the commit that adds the stories. Done at /ship: idea-goal (#158) and cto-brief (#159) merge first, so this branch no longer changes their specs. 2026-11-30 |
| O7  | `test-e2e-chrome-lookup`, `test-e2e-node-lookup` and `test-e2e-rendered-drift` fail on this computer, which has no Node. | flag | build | user | Decided alone | Chose: leave them red. They fail the same way on `main` at `7626fb0`. Other: install Node and run them. Undo: nothing to undo; run the three tests on a computer with Node. 2026-11-30 |

## Glossary

- **story** — one real example walked in numbered steps, then one analogy from ordinary life, and one line on where the analogy stops working.
- **analogy** — a thing from ordinary life that works like the design, such as a passport office for a check that reads only new passports.
- **stop** — a reply where a stage hands back to the user: a `/spec` pause, or the last reply of a stage.
- **after-save check** — a script that Claude Code runs right after Claude writes or edits a file (a PostToolUse hook).
- **Done when** — a checkable point that says the goal is met, written from the user's own answer.
- **base branch** — the branch that this work will merge into, usually `main`. "Old" means a doc that is already there.
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
