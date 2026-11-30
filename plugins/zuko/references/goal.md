# The goal

Each idea has one goal and two to four Done when points. `/shape` writes them,
`/spec` copies them into each spec, and each stop shows them. One copy of the
formats — never restate them in a skill, or the copies drift apart.

## Locking the goal at /shape

`/shape` asks until three lock tests pass. It has no question limit.

1. Claude tells the idea back as a story, with a real example: a real person,
   a real date, what they do today and what they do with the idea.
2. Each point has a yes-or-no test, said in the read-back.
3. The user answers "Yes, that's it" to the read-back.

Before it writes the shape, `/shape` prints the read-back, then asks in the
question prompt:

```text
Here is the idea as I understand it.

On 2 December, Aisha in finance needs November's refunds for the bank. Today she asks an engineer, and waits two days. With this idea, she picks November, gets one file, and opens it in Excel.

Goal: Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when, and how each one is checked:
  1. Any month. Yes when a test exports March and gets all 41 March refunds.
  2. Opens in a spreadsheet. Yes when the file opens in Excel and Google Sheets with no fix-up.
  3. No engineer. Yes when Aisha exports a month alone, with no ticket.
```

The question is "Is that the goal?", with the answers "Yes, that's it" and
"Not yet". A typed reply is a correction: `/shape` asks again and prints a new
read-back. "Not yet" asks again too. The goal is written only after "Yes,
that's it".

## The Goal section in a shape

It goes right before `## Problem`, so that a shape and a spec start the same
way.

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
- A point is written so that it can be checked. Its yes-or-no test is said in
  the read-back, not written in the doc.

## The Completes column

The slice table gets a Completes column, right after Slice:

```markdown
| # | Slice | Completes | What ships | Why this order |
|---|-------|-----------|------------|----------------|
| 1 | refund-csv | 1, 2 | ... | ... |
| 2 | finance-button | 3 | ... | ... |
| 3 | vat-columns | none | ... | ... |
```

Each Completes cell is point numbers, such as `1` or `1, 2`, or the word
`none`. Each number is a point in the Goal. Text such as "supports 1 and 4"
fails the check.

## The Goal section in a spec

It goes right before `## Problem`. The spec copies the goal line and every
point from the shape. The Locked line says where the goal came from. The
points that this slice completes, from its Completes cell, end with "_This
slice completes it._".

```markdown
## Goal

**Locked:** 2026-12-02, by the user after the read-back. Copied from the shape.

Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when:

1. **Any month.** Finance picks a month and gets every refund in it. _This slice completes it._
2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up. _This slice completes it._
3. **No engineer.** Finance does it alone, with no ticket.
```

A spec with no shape, or with an old shape that has no Goal, asks for the
goal line and its points at pause 1. Its Locked line says "**Locked:**
2026-12-02, by the user at pause 1.".

## The opening of each stop

Each stop opens with these lines, before anything else:

```text
Goal: Finance pulls any month of refunds into a spreadsheet, without asking an engineer.
  1. Any month              <- this slice
  2. Opens in a spreadsheet <- this slice
  3. No engineer
```

A stop is each `/spec` pause, and the last reply of `/shape`, `/build`,
`/review` and `/ship`. Progress notes do not repeat it. Each point shows its
bold name only. `/shape` prints no "this slice" marks.

A doc with no goal that is already on the base branch opens with one line:
`Goal: none, older shape.` Then the stage goes on. Nothing is written into the
old file.

## An answer that does not fit the goal

No answer at a pause changes a locked goal. An answer at a pause that would
change the goal gets this line, and the answer is not taken:

```text
That answer does not fit the goal: "also email the file to the bank every Friday" is not in it. To change the goal, run /shape continue refund-export.
```

## Changing the goal

The user changes a goal only by asking, through `/shape continue {idea}`.
`/shape` then runs the same read-back and the three lock tests. On "Yes,
that's it", it writes a new Locked line and adds a Resolved row with the old
goal to the open-items table. It then copies the new goal into each spec of
the idea that is not Shipped. A Shipped spec keeps the goal that it shipped
with.
