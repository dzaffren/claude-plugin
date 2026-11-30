# The brief

Each stop prints the same four parts: Goal, Where we are, Your call and Next.
Each shape and spec opens with the last three parts. One copy of the formats —
never restate them in a skill, or the copies drift apart.

A stop is each `/spec` pause, `/ship`'s asks before the push and the merge,
and the last reply of `/shape`, `/build`, `/review` and `/ship`. Progress
notes stay as they are. A small fix on the short route uses the same four
parts.

## A stop in the terminal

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

- **Goal:** as `goal.md` › "The opening of each stop" says.
- **Where we are:** one line for each change since the last stop, then the
  details for this stop, from the table below. A diagram is in ASCII (D23).
  A stop that explains a flow ends its details with a story, as `voice.md` ›
  "Stories" says.
- **Your call:** each thing that waits for the user, one numbered line each,
  with its tag, as "The tags under Your call" says. The question prompt then
  asks each one. Nothing waits → `Your call: none`.
- **Next:** one action or one command.

## The tags under Your call

| Tag | When |
| --- | ---- |
| `fits Done when 2` | The answer changes how point 2 is met. Name each point that it touches: `fits Done when 1, 3`. |
| `detail only` | The answer changes no point. It is still asked (D39). |

A doc with no goal (`Goal: none, older shape.`) gets no tags. An answer that
would change the goal gets the "does not fit the goal" line from `goal.md`.

## What each stop puts in its parts

| Stop | Where we are: details | Your call | Next |
| ---- | --------------------- | --------- | ---- |
| `/shape`, at its end | the problem, the Today diagram, the slice map and the slice table | each open item, then "Which slice do we spec first?" | `/spec {slice}` |
| `/spec` pause 1 | the flow diagram, the scenarios and the slice test | each open item, then the approval | approve, then pause 2 |
| `/spec` pause 2 | the interface map, and the preview link when there is one | each open item, then the approval | approve, then pause 3 |
| `/spec` pause 3 | the architecture diagram, the riskiest choice, and the drafted decisions | none: running `/build` approves the plan | `/build {slice}` |
| `/build`, at its end | the parts of the build and their results, the tests, the e2e result, the flag and the branch | each choice made without you, with how to undo it | `/review {slice}` |
| `/review`, at its end | the findings, in the layout of `/review` › "Report and fix" | each choice made without you, with how to undo it | `/ship {slice}` |
| `/ship`, before the push | the commits and the files that go out | "Push feat/refund-csv?" | the push, then the PR |
| `/ship`, before the merge | the PR link and the CI result | "Merge PR #160?" | the merge |
| `/ship`, at its end | the PR body | the PR's own Your call rows | the next slice, and its `/spec` command |

## The brief at the top of a doc

Each new shape and spec has one `## Brief` section. It is the first `## `
heading, and `## Goal` comes right after it. In a spec it goes after the
two-sentence summary. In a shape it goes after the Project type line.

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

- **Where we are** holds the one-line changes from the last stop, with no
  details. The details are in the doc's own sections.
- **Your call** holds the same items as the last stop.
- Each stop rewrites the whole section, and its Updated line names the stop.

The Stop hook fails a new shape or spec with no `## Brief` at its top, with a
part missing, or with a `## Brief` that is not right above `## Goal`. It
cannot see whether the brief is up to date.
