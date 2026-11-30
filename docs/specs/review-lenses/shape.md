# Review lenses

**Project type:** CLI/Library · **Status:** Shaped

## Brief

_Updated 2026-11-30 by /build scale-lens._

**Where we are**

- The goal is locked, with three Done when points.
- scale-lens, claim-tags and smell-list are Refined. pr-feedback is parked.
- scale-lens is being built.

**Your call**

- None.

**Next:** `/build scale-lens`, then `/build claim-tags` and `/build smell-list`.

## Goal

**Locked:** 2026-11-30, by the user after the read-back.

/review catches the code that breaks at size or is hard to change, and a clean PR gets no noise.

Done when:

1. **Nothing planted is missed.** Each slice's seeded run reports every planted problem.
   Owed by smell-list.
2. **A clean PR stays clean.** Each clean twin gets no finding and no smell.
   Owed by smell-list.
3. **You know what to check.** Each confirmed finding marks every step read or guessed.
   Met 2026-11-30 by claim-tags: in the seeded run each of the 5 surviving findings printed its steps marked read or guessed, all 16 read marks named a line the reviewer saw, and test-e2e-claim-tags.sh passes 21 of 21.

## Problem

`/review` does not check for code that breaks only at a larger size, or for code that is hard to change. Its verifier cannot tell which part of a claim was read and which part was guessed, and `/ship` ignores PR comments.

**Done when:** a clean PR gets no finding, and the review misses none of the problems planted in each slice's seeded repo (O4).

## Today

```mermaid
flowchart LR
  D[diff] -->|added, deleted and caller lines| R[reviewer agent]
  R -->|five lenses, no scale or smell question| F[findings]
  F -->|bare claim, no read or guessed mark| V[finding-verifier]
  V -->|kept findings| RP[review report]
  RP -->|report and spec| S["/ship"]
  S -->|opens| PR[GitHub PR]
  C((person or bot)) -.->|comment, pain: nothing reads it| PR
```

These ideas come from the research in GitHub issues #114, #113, #119 and #120, not from a review that failed (O1).

## Slices

```mermaid
flowchart LR
  S1[1 scale-lens] -->|seeded repo with planted problems| S2[2 claim-tags]
  S1 -->|seeded repo with planted problems| S3[3 smell-list]
  S2 -->|read or guessed mark on each item| S3
  S4[4 pr-feedback]
```

| # | Slice | Completes | What ships | Why this order |
|---|-------|-----------|-----------|----------------|
| 1 | scale-lens | 1, 2 | The reviewer gets a sixth lens. It reports one query or call for each item in a loop, a check-then-write step that two runs can race through, and a list or table that only grows. Each finding names the size where the code breaks, against the spec's Load row. A seeded repo has the three planted problems and a clean twin. | It catches a new kind of bug on its own. Slices 2 and 3 use its seeded repo. |
| 2 | claim-tags | 3 | In the `/review` report, each step of a finding's failing case is marked read, which means the reviewer opened that line in this review, or guessed. The marks are for the user, to show what to check by hand. The verifier stays blind and never sees them (O8). | The scale findings from slice 1 are its first test. |
| 3 | smell-list | 1, 2 | The reviewer also lists code smells, such as a long function or copied logic, as "possible X" under a "Worth a look" part of the report. The list never blocks `/ship`. A written rule of the repo always wins over a smell. | It has the lowest risk, because it never blocks. After slice 2, each smell carries its marks. |
| 4 | pr-feedback | none | `/ship` reads the comments on its PR. It checks each comment against the code before it changes anything. When it does not agree with a comment, it gives the reason. | It works in a different stage, and no other slice needs it. |

## Not doing

- **Blast radius (#119).** This lists every caller of the changed code. Review already checks a changed caller that sends new input into old code (D15). The user put it aside, to look at again after these slices ship (O3).
- **Smells that block `/ship`.** The user chose a separate list that never blocks (O2).
- **A speed budget and a measure-first loop (#155).** These go to the build-discipline idea.
- **knip and jscpd output as reviewer evidence (#127).** This goes to the merge-checks idea.
- **The ruling format and the "cannot verify" bucket (#120).** A row for each choice made without you (Decided alone) already records the choice, the other choice and the undo. Review leads (#145) already keep the claims that the review cannot settle.
- **A graph query before `/shape` and `/debug` (#119).** It is not part of review.

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| -- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | What went wrong that starts this idea? | question | shape | user | Resolved | Nothing failed. The idea comes from the research in #112. |
| O2 | Do code smells block `/ship`? | question | shape | user | Resolved | No. They go in a separate "Worth a look" list that never blocks. |
| O3 | Is blast radius in scope? | question | shape | user | Resolved | No. It is put aside, to look at again later. |
| O4 | How do we prove that review misses nothing and stays quiet on a clean diff? | question | shape | user | Resolved | Each slice has a seeded run: planted problems and a clean twin, through one headless `/review` at `/build`. The text checks still run in CI. |
| O5 | Does a verifier check each smell before the user sees it? | question | shape | user | Handed to smell-list | — |
| O6 | Does zuko post its PR reply itself or draft it, and do bot comments count? | question | shape | user | Handed to pr-feedback | — |
| O7 | What does the scale lens do when there is no spec, or no Load row? | question | shape | user | Handed to scale-lens | — |
| O8 | Does the verifier see the read and guessed marks? | question | spec claim-tags p1 | user | Resolved | No. The verifier never sees the reviewer's steps, and it already rejects a step that it did not read. The marks show only in the report, for the user. Decided 2026-11-30. |

## Glossary

- **Lens** — one kind of question that the reviewer asks of every diff, such as security or coverage.
- **Verifier** — the second agent in `/review`. It checks each finding against the code, and rejects it by default.
- **Seeded run** — one real `/review` on a test repo with planted problems. Its output is saved in the spec.
- **Clean twin** — the same code as a planted problem, written the safe way. The review must report nothing on it.
- **Headless** — Claude Code run from a script, with no person typing.
- **Race** — two runs at the same moment both pass a check that only one should pass.
- **Load row** — the row in each spec's plan that says how much data or traffic to expect.
- **Code smell** — a pattern from Martin Fowler's list that often points to a design problem, such as a very long function.
- **D15** — the decision that review covers added lines, deleted lines and changed callers.
