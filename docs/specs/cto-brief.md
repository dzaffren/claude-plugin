# cto-brief

**Version:** v1 · **Status:** Shipped · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** `idea-goal` — the Goal part of each stop, and the `## Goal` section that the file brief sits on

Each stop from `/shape` to `/ship` prints the same four parts: Goal, Where we are, Your call, Next. Each shape and spec opens with the same brief, and each stage keeps it current.

## Brief

_Updated 2026-11-30 by /ship cto-brief._

**Where we are**

- Shipped: each stop from `/shape` to `/ship` prints Goal, Where we are, Your call and Next.
- Each new shape and spec opens with a `## Brief`, and the Stop hook fails one that has none.

**Your call**

- None.

**Next:** `/ship story-flow`. It is built and reviewed on `feat/story-flow`.

## Goal

**Locked:** 2026-11-26, by the user after the read-back. Copied from the shape.

You keep each idea's goal in sight from `/shape` to `/ship`, and you understand every zuko reply well enough to decide.

Done when:

1. **Goal shown everywhere.** Each reply from `/shape` to `/ship`, and the top of each shape and spec, shows the goal line and its points. _This slice completes it, with idea-goal._
2. **Goal checked at ship.** `/ship` and `/status` say which points are met, and which slice still owes each one.
3. **Plain words in files.** The word check passes on each shape and spec: no zuko label used alone, no listed metaphor and no listed hard word.
4. **You follow a real idea.** On the next real idea, you read each reply to the end and can say what it decided, with no re-explaining. You judge this point. _This slice completes it._

## Problem

Each stage ends with a reply in its own layout. `/spec` prints a diagram, the scenarios and the open items (`plugins/zuko/skills/spec/SKILL.md:75`). `/build` prints its parts of the build, tests and flag (`skills/build/SKILL.md:137`). `/review` prints its findings table, and `/ship` prints the PR body. The user has to find, in each layout, what was decided, what waits for them, and what comes next.

A real example: on the ask-up-front idea, the user approved pauses without understanding them, and asked again and again where things stood (goal-thread shape, "Today"). An open question at a pause also reads as the idea drifting, because nothing says what the question changes for the goal (shape O5).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes: the stage skills print the parts, the shape and spec write the brief, and the Stop hook checks it |
| One e2e test walks it         | yes: a new spec with no brief fails the check, and the same spec with the brief passes |
| Worth shipping alone          | yes: the next stop that the user reads has the same four parts, in the same order |
| Fits (≤5 scenarios, ≤2 areas) | yes: 5 scenarios, in `skills/` and `scripts/` |

**Path:** full. Every stage's last reply changes, and the slice adds a new section to each new doc and a new check.

## User story

As the person who runs zuko, I want every stop to say the goal, where we are, what waits for me and what is next, in the same order, so that I can decide without asking again.

## Flow

```mermaid
flowchart LR
    ST["a stop: /spec pause, or the last reply of /shape, /build, /review, /ship"] -- "Goal" --> R[reply]
    ST -- "Where we are: one line per change, then the details" --> R
    ST -- "Your call: each item and how it fits the goal" --> R
    ST -- "Next: the one command" --> R
    R -- "reads it to the end, answers Your call" --> U((User))
    ST -- "rewrites the brief at the top" --> F["shape.md or {slice}.md"]
    GC["Stop hook brief check"] -- "fails a new doc with no brief" --> F
```

At each stop, the stage prints the four parts in order and rewrites the brief at the top of the doc. The user reads the reply and answers what is under Your call. The Stop hook fails a new doc that has no brief.

## Acceptance criteria

```gherkin
Scenario: A /spec pause prints the four parts, with the details under Where we are
  Given docs/specs/refund-csv.md has 4 scenarios and 2 open questions at pause 1
  When /spec refund-csv stops at pause 1
  Then the reply has Goal, Where we are, Your call and Next, in that order
  And Where we are starts with one line for each change since the last stop
  And the flow diagram and the 4 scenarios follow, under Where we are

Scenario: Each item under Your call says how it fits the goal
  Given the open question "Do refunds over 10,000 MYR go in the file?"
  When /spec refund-csv stops at pause 1
  Then that item under Your call says "fits Done when 1"
  And the question "Which column order?" says "detail only"
  And the question prompt still asks both

Scenario: A stage that never asks lists the choices it made alone
  Given /build refund-csv chose to drop the VAT column, and wrote a row for it
  When /build reaches its last reply
  Then Your call lists "dropped the VAT column", with how to undo it
  When /review refund-csv made no choice alone
  Then its reply says "Your call: none"

Scenario: Each shape and spec opens with the brief, and each stage keeps it current
  Given docs/specs/refund-csv.md is at pause 2
  When /spec refund-csv stops at pause 3
  Then the top of refund-csv.md has Where we are, Your call and Next, right above ## Goal
  And its Where we are says pause 3 is written, and its Next says "/build refund-csv"

Scenario: A new doc with no brief fails the check
  Given docs/specs/refund-csv.md is new on this branch and has no brief
  When the turn ends
  Then the Stop hook fails with "docs/specs/refund-csv.md has no brief at its top"
  And docs/specs/rm-forms.md, an old spec on the base branch, passes
```

## Scope

**In:**

- Each stop from `/shape` to `/ship` prints Goal, Where we are, Your call and Next, in that order, in plain words, with no length cap (shape O4).
- Only the stops: each `/spec` pause, `/ship`'s asks before the push and the merge, and the last reply of each stage. Progress notes stay as they are (O4, O7).
- Where we are starts with one line for each change since the last stop (shape O7). The details follow under it: diagrams, scenarios, review findings and the PR body (O1).
- Each item under Your call says how it fits the goal, such as "fits Done when 2" or "detail only" (shape O5). Every unknown is still asked in the question prompt (D39).
- `/build` and `/review` never stop to ask (D42), so their Your call lists the choices made without you, with how to undo each. "Your call: none" is a valid part (shape O33).
- Small fixes on the short route use the same four parts (shape O33).
- Each shape and spec opens with a brief: Where we are, Your call and Next, right above `## Goal`, which is the fourth part (O2, shape O6). Each stage rewrites it at its end (shape O32).
- A check at Stop fails a new shape or spec with no brief or with a part missing. A doc that is already on the base branch passes (O3).

**Out:**

- The Goal part itself, and the "does not fit the goal" line for an answer: `idea-goal`, slice 3.
- Stories and analogies in Where we are: `story-flow`, slice 5.
- Which points are met at `/ship`: `goal-check`, slice 6.
- `/release`, `/status` and the helper stages (shape O30).
- A check that the brief is up to date. A script can see that the parts are there, not that they are true.

## Interface

Two readers use the brief: the user reads it at each stop and at the top of each doc, and the Stop hook checks the doc.

```mermaid
flowchart LR
    G["references/goal.md (idea-goal)"] -- "goal opening, does-not-fit line" --> B["references/brief.md"]
    B -- "four parts, tags, per-stage table" --> ST["stop: /shape, /spec pauses, /build, /review, /ship"]
    ST -- "Goal, Where we are, Your call, Next" --> U((User))
    ST -- "## Brief: Where we are, Your call, Next" --> F["shape.md or {slice}.md"]
    F -- "## Brief, then ## Goal" --> GC["goal.py check"]
    GC -- "one line for each missing part" --> C[Claude]
```

A new reference, `brief.md`, holds the four parts and the table below, and each stop follows it. The stop prints the parts to the user and writes three of them at the top of the doc. The Stop hook check reads that brief.

1. `/spec refund-csv` reaches pause 1 on 2 December 2026.
2. It prints Goal, Where we are, Your call and Next to the user, as `brief.md` says.
3. It writes the same Where we are, Your call and Next into the `## Brief` at the top of `refund-csv.md`.
4. At Stop, `goal.py check` reads the brief and prints one line for each missing part.

**Like:** the handover sheet at a hospital shift change, read out at the bed and then left on it.

**Where it stops:** a nurse reads the sheet and judges it. The check sees only that each box is filled.

### A stop in the terminal

Each stop prints these four parts, in this order, with these labels:

```text
Goal: Finance pulls any month of refunds into a spreadsheet, without asking an engineer.
  1. Any month              <- this slice
  2. Opens in a spreadsheet <- this slice
  3. No engineer

Where we are
  - Pause 1 of refund-csv is written.
  - 4 scenarios, 2 of them errors.
  - Slice test passes: 4 scenarios, 2 areas.

  Finance ──picks Nov──► /refunds/export
          ◄──refunds-2026-11.csv──┘

  Scenario: Export November
    Given 41 refunds in November 2026
    When Aisha picks November
    Then she gets refunds-2026-11.csv with 41 rows

Your call
  1. Do refunds over 10,000 MYR go in the file?   fits Done when 1
  2. Which column order?                          detail only

Next
  Answer the 2 questions, then approve pause 1.
```

- **Goal:** as `references/goal.md` says (idea-goal).
- **Where we are:** one line for each change since the last stop, then the details for this stop, from the table below. A diagram is in ASCII (D23).
- **Your call:** each thing that waits for the user, one numbered line each, with its tag. The question prompt then asks each one. Nothing waits → `Your call: none`.
- **Next:** one action or one command.

### The tags under Your call

| Tag | When |
| --- | ---- |
| `fits Done when 2` | The answer changes how point 2 is met. Name each point that it touches: `fits Done when 1, 3`. |
| `detail only` | The answer changes no point. It is still asked (D39). |

A doc with no goal (`Goal: none, older shape.`) gets no tags. An answer that would change the goal gets the "does not fit the goal" line from `goal.md`.

### What each stop puts in its parts

| Stop | Where we are: details | Your call | Next |
| ---- | --------------------- | --------- | ---- |
| `/shape`, at its end | the problem, the Today diagram, the slice map and the slice table | each open item, then "Which slice do we spec first?" | `/spec {slice}` |
| `/spec` pause 1 | the flow diagram, the scenarios and the slice test | each open item, then the approval | approve, then pause 2 |
| `/spec` pause 2 | the interface map, and the preview link when there is one | each open item, then the approval | approve, then pause 3 |
| `/spec` pause 3 | the architecture diagram, the riskiest choice, and the drafted decisions | none: running `/build` approves the plan | `/build {slice}` |
| `/build`, at its end | the parts of the build and their results, the tests, the e2e result, the flag and the branch | each choice made without you, with how to undo it | `/review {slice}` |
| `/review`, at its end | the findings, in the layout of `skills/review/SKILL.md:165` | each choice made without you, with how to undo it | `/ship {slice}` |
| `/ship`, before the push | the commits and the files that go out | "Push feat/refund-csv?" | the push, then the PR |
| `/ship`, before the merge | the PR link and the CI result | "Merge PR #160?" | the merge |
| `/ship`, at its end | the PR body | the PR's own Your call rows | the next slice, and its `/spec` command |

### The brief at the top of a doc

Each new shape and spec has one `## Brief` section. It is the first `## ` heading, and `## Goal` comes right after it (O5, O6). In a spec it goes after the two-sentence summary. In a shape it goes after the Project type line.

```markdown
## Brief

_Updated 2026-12-03 by /spec refund-csv pause 3._

**Where we are**

- Pause 3 is written: the technical plan.
- 12 questions answered, 0 open.

**Your call**

- None. Running `/build refund-csv` approves the plan.

**Next:** `/build refund-csv`

## Goal
...
```

- **Where we are** holds the one-line changes from the last stop, with no details. The details are in the doc's own sections.
- **Your call** holds the same items as the last stop.
- Each stop rewrites the whole section, and its Updated line names the stop.

### The check's messages

The Stop hook adds these lines to its "Spec gate check failed:" list:

```text
- docs/specs/refund-csv.md has no ## Brief at its top. A new shape or spec opens with it.
- docs/specs/refund-csv.md ## Brief has no **Where we are** part.
- docs/specs/refund-csv.md ## Brief has no **Your call** part.
- docs/specs/refund-csv.md ## Brief has no **Next** part.
- docs/specs/refund-csv.md ## Brief is not right above ## Goal.
```

The check judges only a doc that is new on this branch, as the goal check does (D183). It cannot see whether the brief is up to date.

## Technical plan

### Approach

A new reference, `references/brief.md`, holds the Interface section: the four parts, the tags, the table of stops and the `## Brief` format. Each stage's stop points to it, as the stops point to `goal.md` after idea-goal. The `goal.py` check from idea-goal gains the brief check, so one script reads the top of each new doc.

Relies on: the Stop hooks judge only the docs this work touched (D35), every unknown at a pause is asked in the question prompt (D39), `/build` and `/review` never stop to ask (D42), each stage prints its whole stop in the terminal (D163), the terminal draws diagrams in ASCII (D23), idea-goal's goal check on new docs only (D183), and the entries drafted below (D186, D187).

```mermaid
flowchart TB
    subgraph refs["references/"]
        BR["brief.md (new)"]
        GO["goal.md (idea-goal)"]
    end
    subgraph skills["skills/"]
        SH["shape/SKILL.md"]
        SP["spec/SKILL.md and spec-template.md"]
        BU["build, review, ship SKILL.md"]
    end
    SH -- "stop layout, ## Brief" --> BR
    SP -- "stop layout, ## Brief" --> BR
    BU -- "stop layout, ## Brief" --> BR
    BR -- "the Goal part" --> GO
    VG["verify-gates.sh"] -- "touched docs" --> GP["lib/goal.py check"]
    GP -- "## Brief, then ## Goal" --> D["new shape.md or {slice}.md"]
```

The skills read the stop layout from `brief.md`, and `brief.md` takes the Goal part from `goal.md`. At Stop, `goal.py` reads the brief and the goal at the top of each new doc.

```mermaid
sequenceDiagram
    participant U as User
    participant C as Claude in /build
    participant F as docs/specs/refund-csv.md
    participant V as verify-gates.sh
    participant G as goal.py
    C->>F: Status Built, rows for the choices made alone
    C->>F: rewrite ## Brief: Updated by /build, Your call, Next /review
    C->>U: Goal, Where we are, Your call, Next
    C->>V: the turn ends
    V->>G: check <project> <docs>
    G-->>V: no finding: ## Brief is first, ## Goal is next
    V-->>C: exit 0
```

1. `/build` finishes and writes its rows into the spec.
2. It rewrites `## Brief` with the same Where we are, Your call and Next that it is about to print.
3. It prints the four parts to the user.
4. At Stop, `goal.py` reads the top of the doc. The brief is there, so the turn passes.

**Like:** the handover sheet at a hospital shift change. Each nurse fills the same four boxes, in the same order: why the patient is here, what changed, what the next nurse must decide, and what to do next. The sheet also stays on the bed.

**Where it stops:** at the check. A script sees that the boxes are filled, not that they are true.

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/references/brief.md` | New. The Interface section, word for word, from "A stop in the terminal" to "The brief at the top of a doc". | Scenarios 1 to 4 |
| `plugins/zuko/skills/shape/SKILL.md:117` | The step 6 template gets `## Brief` after the Project type line, right above `## Goal`. The terminal print at `:160` becomes the four parts, as `brief.md` says for `/shape`. | Scenarios 1, 4 |
| `plugins/zuko/skills/spec/SKILL.md:75`, `:168`, `:234` | Each pause's stop prints the four parts, and rewrites `## Brief`, as `brief.md` says for that pause. | Scenarios 1, 2, 4 |
| `plugins/zuko/skills/spec/references/spec-template.md:9` | A `## Brief` section after the two-sentence summary, right above `## Goal`. | Scenario 4 |
| `plugins/zuko/skills/build/SKILL.md:135` | Step 7 prints the four parts and rewrites `## Brief`. Your call lists each `Decided alone` row with its Undo. | Scenario 3 |
| `plugins/zuko/skills/review/SKILL.md:163` | The report layout goes under Where we are. Your call lists the choices made alone. The brief is rewritten with the fix commits. | Scenario 3 |
| `plugins/zuko/skills/ship/SKILL.md:41`, `:160`, `:213`, `:242` | The refresh rewrites `## Brief` as it will read after the merge: Shipped, and the next slice's `/spec` command. The asks before the push and the merge, and the last reply, print the four parts. | Scenarios 1, 4 |
| `plugins/zuko/scripts/lib/goal.py` | `check` also reads a new doc's first `## ` heading. It prints the three messages in the Interface section when `## Brief` is missing, not first, missing a part, or not right above `## Goal`. | Scenario 5 |
| `plugins/zuko/scripts/tests/test-brief.sh` | New. The `goal.py` brief cases, and a check that each of the five skills names `brief.md` at its stops. | Scenarios 1 to 5 |
| `plugins/zuko/scripts/tests/test-e2e-cto-brief.sh` | New e2e test. | All |
| The five test files that idea-goal gives a Goal | Each new doc fixture also gets a short `## Brief` above its Goal. | Keeps the suite green |

Reusing: idea-goal's `goal.py` walk, its base-branch test and its `path TAB message` output. `stop_scope.base_commit` and `fence.closes`, through `goal.py`. In the tests: `run.sh`'s `expect_exit`, `expect_match` and `expect_no_match`, and the `new_repo` and `g` helpers as `test-stop-scope.sh:10` defines them. The PR's own Your call rows come from `pr_body.py render`, unchanged (`scripts/lib/pr_body.py:143`).

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `references/brief.md` | Scenarios 1 to 4: nine stops in five skills print the same four parts. One file keeps them the same. `goal.md` holds the goal formats, and a stop layout is a separate rule. |
| The brief check in `goal.py` | Scenario 5, and the user's answer to check the brief (O3). It reads the same top of the same new docs as the goal check, so it adds no script and no git call. |

No config option, no new dependency, no new hook.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | No new process: the brief check runs inside the `goal.py` call that idea-goal adds. |
| **Breaks first**     | Nothing at 10 times the docs. The check reads a few lines at the top of each new doc. |
| **Security surface** | None new. `goal.py` reads the same paths, under `docs/specs/`, that `stop_scope.py` lists. |
| **Proof it works**   | "has no ## Brief at its top" in a "Spec gate check failed:" list, the first time a new spec is saved without one. And the next real stop prints the four labels. |
| **Rollout**          | Ships in the next zuko release, with no flag. Rollback: revert the commit. Without the check, the skill text still asks for the brief. |

### Test plan

Each test runs in a scratch git repo with a `main` branch and a work branch, because the verdict depends on what is on the base branch.

| Scenario | Test | Command |
| -------- | ---- | ------- |
| 1. A pause prints the four parts | `test-brief.sh`: `spec/SKILL.md` names `brief.md` at the three pauses; `brief.md` has the four labels in order | `bash plugins/zuko/scripts/tests/run.sh brief` |
| 2. Each item says how it fits the goal | `test-brief.sh`: `brief.md` has both tags, and the rule that a tagged item is still asked | same |
| 3. A stage that never asks lists its choices | `test-brief.sh`: `build` and `review` name `brief.md`, and `brief.md` has "Your call: none" | same |
| 4. The brief at the top, kept current | `test-brief.sh`: the shape template and `spec-template.md` have `## Brief` right above `## Goal`; `ship` rewrites it in the refresh | same |
| 5. The check | `test-brief.sh`: no Brief, a Brief second, a Brief with no Your call, and a Brief with Problem between it and Goal each fail; an old spec with no Brief passes | same |
| What Claude prints at a real stop | by hand, at the next real `/spec` pause | — |

**E2E:** `test-e2e-cto-brief.sh`. In a scratch repo with `docs/specs/rm-forms.md` on `main`, it writes a new `docs/specs/refund-csv.md` with a Goal and no Brief, and runs `verify-gates.sh`. It expects exit 2 and "has no ## Brief at its top". It adds the Brief from the Interface section, runs the gate again, and expects exit 0. The old rm-forms spec gets no line. Run it with `bash plugins/zuko/scripts/tests/run.sh e2e-cto-brief`.

The whole suite: `bash plugins/zuko/scripts/tests/run.sh`.

### Chunks

`Single chunk`: the build does not split. The skill text, `brief.md` and the check share one format, and `goal.py` comes from idea-goal.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| The four parts are a prompt rule, and no script sees a reply. A stop may skip a part. | One file holds the layout, and each stop points to it. The user checks it at the next real `/spec` pause. |
| A brief in a file can be out of date: a stop rewrites it, but a hand edit does not. | Each brief names its Updated stop. The next stop rewrites it. |
| This plan rests on `goal.py` and `goal.md`, which idea-goal has not built yet. | This branch starts from `feat/idea-goal`, and builds after idea-goal merges. |
| The numbers of the two decisions below assume that idea-goal records its three first (D183 to D185, then D186 and D187). | `/build` takes the next free numbers, and edits the spec to match. |

### Decisions to record

Recorded as D186 and D187.

## Review

2026-11-30 · 2 raw findings, 2 survived, 2 fixed.

- quality · `plugins/zuko/references/brief.md:7` · `goal.md` takes its list of stops from `brief.md`, so the `/ship` asks open with the Goal · `88755f9`
- quality · `docs/specs/cto-brief.md:346` · the Test plan and E2E commands drop the second `test-` prefix that `run.sh` adds · `7b2567a`

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | Where do the long details go at a stop: the diagram, the scenarios, the findings? | question | spec p1 | user | Resolved | Under Where we are, after the one-line changes. Nothing is cut. 2026-11-28 |
| O2  | Does the brief at the top of a file copy the goal again? | question | spec p1 | user | Resolved | No. The brief has three parts, right above `## Goal`, which is the fourth. 2026-11-28 |
| O3  | Does a script check that each new shape and spec has the brief? | question | spec p1 | user | Resolved | Yes, at Stop: the parts must be there. It cannot check that they are up to date. 2026-11-28 |
| O4  | Which replies use the four parts? | question | spec p1 | user | Resolved | Only the stops: each `/spec` pause and the last reply of each stage. 2026-11-28 |
| O5  | In a shape, idea-goal put `## Goal` after `## Problem`. Where does the brief go? | question | spec p2 | user | Resolved | Brief, then Goal, then Problem, in shapes and specs alike. The idea-goal spec now puts the shape's Goal before Problem. 2026-11-28 |
| O6  | How does the brief look in the file: one section, or three headings? | question | spec p2 | user | Resolved | One `## Brief` section with three bold labels and an Updated line. 2026-11-28 |
| O7  | Are `/ship`'s asks before the push and before the merge stops, with the four parts? | question | spec p2 | user | Resolved | Yes, both. 2026-11-28 |
| O8  | `test-e2e-chrome-lookup`, `test-e2e-node-lookup` and `test-e2e-rendered-drift` fail on this computer, which has no Node. | flag | build | user | Decided alone | Chose: leave them red. They fail the same way on `main` at `7626fb0`. Other: install Node and run them. Undo: nothing to undo; run the three tests on a computer with Node. 2026-11-30 |
| O9  | `idea-goal.md` is new on this branch, because idea-goal has not merged to `main`. So the brief check failed it, and the gate could not pass. | flag | build | user | Decided alone | Chose: give `docs/specs/idea-goal.md` a `## Brief` right above its Goal. Other: leave it with no brief, and let the gate fail each turn until idea-goal merges. Undo: remove the `## Brief` from `idea-goal.md`. After idea-goal merges, the check does not judge it. Done at /ship: idea-goal merged first (#158), so this branch no longer changes `idea-goal.md`. 2026-11-30 |
| O10 | The Interface listed the message for a brief with no Your call part only. A brief can also have no Where we are or no Next part. | flag | build | user | Decided alone | Chose: `goal.py` prints one line for each missing part, such as "## Brief has no **Next** part.", and the Interface lists all three. Other: check only the Your call part. Undo: check only "Your call" in `PARTS` in `lib/goal.py`, and remove the two lines from the Interface. 2026-11-30 |

## Glossary

- **stop** — a reply where a stage hands back to the user: a `/spec` pause, or the last reply of a stage.
- **brief** — the four parts, Goal, Where we are, Your call and Next, at a stop and at the top of each doc.
- **Done when** — a checkable point that says the goal is met, written from the user's own answer.
- **base branch** — the branch that this work will merge into, usually `main`. "Old" means a doc that is already there.
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
- **Stop hook** — a script that Claude Code runs when Claude ends its turn. It can fail the turn and send Claude back to fix the doc.
