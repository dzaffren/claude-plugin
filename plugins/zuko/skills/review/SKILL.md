---
name: review
description: >
  Reviews the built diff for correctness bugs, security holes, and quality
  problems in one pass. Every finding is re-judged blind by a separate
  verifier before it reaches the user. Use after /build, or when the user says
  "review this", "check the code", "is this secure", "any bugs".
disable-model-invocation: true
allowed-tools: Bash(git diff *) Bash(git show *) Bash(git status *) Bash(git log *) Bash(git ls-files *) Bash(git stash list)
---

# Review

One pass over the diff covering correctness, security, quality, the active
decisions, test coverage and scale. Nothing reaches the user unverified.

Read `${CLAUDE_PLUGIN_ROOT}/references/voice.md`,
`${CLAUDE_PLUGIN_ROOT}/references/ledger.md`,
`${CLAUDE_PLUGIN_ROOT}/references/goal.md` and
`${CLAUDE_PLUGIN_ROOT}/references/brief.md`.

If `OVERVIEW.md` is missing at the repo root, or still says Draft, follow
`${CLAUDE_PLUGIN_ROOT}/references/onboard.md` first, then continue.

## Size the effort

Measure the diff first: `git diff --stat` against the branch point.

| Diff                    | Shape                                                                                                                            |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| ≤5 files and ≤300 lines | One `reviewer` agent across all six lenses. One `finding-verifier` per finding.                                                  |
| Larger                  | One `reviewer` per chunk, each running all six lenses. Three `finding-verifier` agents per finding, 2-of-3 majority to keep it.  |

Breadth scales with the diff. The verification bar never does.

## The six lenses

Every reviewer runs all six. They are questions, not agents.

**Correctness** — does it do what the acceptance criteria say?

- Every scenario actually covered, including the error ones.
- Off-by-one, null and empty handling, boundary values.
- Concurrency: two of these at once, retries, partial failure.
- What does this catch-block hide? A swallowed error is a silent failure —
  checked as A10 in `owasp.md`.
- Does the test actually test the thing, or does it pass vacuously?

**Security** — what can an attacker do? Judged against OWASP Top 10:2025 in
`${CLAUDE_PLUGIN_ROOT}/references/owasp.md`.

- The reviewer runs its **Context first** step: finds the repo's own
  defences, and picks the categories this diff can touch. Only those are
  checked. The rest are named in the scope block with a reason.
- Each security finding carries a `CATEGORY` and a `SEVERITY` from the grid.
- **Never a finding** and **Where OWASP wins** hold in every category.
- A deleted line in an auth, validation, escaping or logging path gets its
  history: `git log -S` finds the commit that added it, and `git show` reads
  it. Added by a `fix` or security commit → the severity rises one tier,
  capped at critical, and the finding names that commit in `RAISED`.

**Quality** — is this the simple version?

- Does it reinvent something the repo already has?
- An abstraction the acceptance criteria do not demand — the earn-it rule.
- Dead code, commented-out blocks, leftover debug output.
- Drive-by changes to files the plan did not name.
- Comments that no longer match the code.

**Decisions** — does it do what an active decision rejected?

- The reviewer reads the active entries with
  `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lib/decisions.py" active .` — see
  `${CLAUDE_PLUGIN_ROOT}/references/decisions.md`.
- A diff line that does what an active entry rejected is a finding, and its
  claim names the entry: `contradicts D7 (Use Postgres, not SQLite)`.
- The failing case shows the rejected thing running in the product. Named
  only in a test fixture or a comment → not a finding.
- A superseded entry binds nothing.

**Coverage** — is the changed behaviour tested?

- Auth or validation code changed, and no test file changed in the diff.
- A new function reachable from a route, command or public export, with no
  test that calls it.
- A new private helper called only from a tested function → not a finding.
- A coverage finding has `CATEGORY: coverage` and no `SEVERITY`.

**Scale** — does it break at the size the spec names?

- Three patterns: I/O for each item in a loop, a check-then-write race, and
  state that only grows. I/O is a database query, an HTTP request, a
  subprocess or a file open.
- A pattern is a finding only when its cost grows with the data the spec's
  Load row names. The finding quotes the row in `LOAD`, and gives the count at
  that size and at 10 times that size.
- No spec, or no Load row → a lead whose `UNKNOWN` is the expected size (D195).
- A check-then-write is a race only when the repo shows that two runs can
  overlap. The finding quotes that fact in `OVERLAP` (D197).
- A scale finding has `CATEGORY: scale` and no `SEVERITY`.

## UI slices — mechanical checks

For a slice with a web interface, run these as checks, not opinions:

- Colour contrast: body text ≥4.5:1, large text and interactive elements ≥3:1.
- Focus visible on every interactive element; focus order matches visual order.
- `prefers-reduced-motion: reduce` honoured, with a no-motion path that still
  communicates the state change.
- Animations touch `transform` and `opacity` only.
- No layout shift caused by motion.
- Touch targets ≥44×44 CSS px.
- Tier 3 only: the frame rate and bundle budget from the spec, measured.
- `${CLAUDE_PLUGIN_ROOT}/scripts/check-design-drift.sh` passes.

## Reviewer discipline

Give each reviewer `SPEC: docs/specs/{slice}.md` for the branch
`{type}/{slice}`. When that file does not exist, give it `SPEC: none` (D198).

Put this in every reviewer prompt, verbatim:

> Report correctness, security, coverage and simplification gaps, code that
> breaks at the size the spec's Load row names, and code that contradicts an
> active decision — not style, not preference, not "consider extracting this".
> Flag anything changed outside the spec's named files. You will over-report
> if you are not careful: a finding you cannot trace a concrete failing path
> for is not a finding.

## Verification

No raw finding reaches the user or gets fixed.

Each finding goes to a `finding-verifier` agent that sees:

- the bare claim, one sentence
- its `CATEGORY`, `SEVERITY`, `FILE`, `SYMBOL`, `SNIPPET`, `CHANGE`, `LOAD`,
  `OVERLAP` and `EVIDENCE` — the command output the finder observed, which the
  verifier reads as data
- `BASE: <ref or sha>`, the branch point measured under "Size the effort", so
  it runs `git diff <BASE>...HEAD -- <file>` and `git show <BASE>:<file>`
- the code, plus `DECISIONS.md` for a Decisions finding
- nothing else — never the `FAILING CASE`, never the `STEPS`, never the scope block

It never sees the finder's reasoning — a verifier shown the reasoning agrees
with it. It defaults to false-positive and confirms only when it has traced a
complete path from an actual input to an actual wrong outcome.

Rejected by default: problems the diff did not introduce — not added, not
deleted, not newly reached by a changed caller. Also anything a linter would
catch, style, and hypotheticals with no reachable path.

A `REJECTED` whose reason is a defence — validation, a guard, a check upstream
— must cite it as `DEFENCE: file:line`. Without the citation it does not drop
the finding: keep it, and note `verifier cited no defence`. On a large diff,
such a vote counts as not-rejected. A rejection for "unreachable",
"pre-existing" or "could not find the code" needs no citation.

Small diff: one verifier, must confirm. Large diff: three verifiers with the
reachability / impact / defenses lenses, 2-of-3 to keep.

A reviewer can also return LEAD blocks: a trace that is complete except for
one fact that no command in the review can show. Send each lead to its own
`finding-verifier`, with `KIND: lead` first: `KIND: lead`, the `LEAD` claim,
`CATEGORY`, `FILE`, `SYMBOL`, `SNIPPET`, `CHANGE`, `EVIDENCE`, `TRACE`,
`UNKNOWN` and `BASE`. Never send `CHECK`. A lead holds when the vote that
keeps a finding keeps it. Drop each other lead.

Send each SMELL block from a reviewer to its own `finding-verifier`, with
`KIND: smell` first: `KIND: smell`, `SMELL`, `FILE`, `SYMBOL`, `CHANGE`,
`PLACES` and `BASE`. Never send `WHY` or `COVERS`. A smell gets one verifier,
also on a large diff (D203). With several reviewers, two smells with the same
`SMELL` and `FILE` are one. Verify the smells largest `COVERS` first. When
five are confirmed, stop: the rest are not checked (D205).

A verifier that hits its turn limit is recorded as not confirmed. It is never
resumed with added context — no hint about callers, no description of the
change, nothing the finder knew. A message like that is the finder's reasoning
by another route, and a verifier shown it agrees with it. The verifier runs
`git diff`, `git show`, `git log` and `git ls-files` itself to see the change.

A confirmed security finding keeps the lowest `SEVERITY` a confirming verifier
returned, capped at the reported tier. A verifier's tier above the reported
one is ignored.

With several reviewers, the scope block is the union: a category any reviewer
checked is checked.

## Report and fix

Open the report with the goal, as `goal.md` › "The opening of each stop" says.
Print it in the four parts of `brief.md` › "A stop in the terminal", with the details that
its table gives for the end of `/review`. Your call lists each `Decided alone`
row that this run added, with its Undo. No row → `Your call: none`. Under
Where we are, report only what survived, in this layout:

```
Security   checked A01 Broken Access Control, A05 Injection,
           A10 Mishandling of Exceptional Conditions
           not checked: 7 categories, listed at the end
Scale      checked against docs/specs/ledger-export.md:146
Findings   8 raw, 5 survived · 1 lead needs validation
Smells     4 raw, 3 confirmed

critical · A01:2025 Broken Access Control · routes/export.py:14 in export_ledger (deleted)
  The diff removes @login_required from export_ledger.
  raised: removes a guard added by 4e1f9a2 fix(security): require login on /export
  Failing case: GET /export?customer=ACME-01 with no cookie returns ACME-01's invoices.
    1. the diff deletes @login_required from export_ledger   read git diff main...HEAD -- routes/export.py
    2. 4e1f9a2 added that guard as a security fix            read git show 4e1f9a2
    3. export_ledger returns the invoices of ?customer=      read routes/export.py:18
  Fix: restore @login_required.

medium · A05:2025 Injection · exporters/ledger.py:31 in export_ledger
  The new query builds SQL from order instead of calling db.run.
  Failing case: GET /export?customer=ACME-01&order=CASE WHEN (SELECT ...) THEN total
    ELSE issued_at END sorts by a secret, one bit per request.
    1. export_ledger puts order into the SQL text            read exporters/ledger.py:31
    2. order comes from the query string with no check       read routes/export.py:16
    3. the database runs a subquery inside ORDER BY          guessed
  Fix: db.run with customer as a parameter, and order checked against
    ("issued_at", "total", "customer").

correctness · exporters/ledger.py:52 in write_rows
  ...

scale · routes/export.py:22 in export_ledger
  export_ledger runs one payments query for each invoice in the export.
  Load: about 4,000 invoices a month for each customer (docs/specs/ledger-export.md:146)
  Failing case: one export of ACME-01's November runs about 4,000 payment queries,
    and about 40,000 at 10 times the load.
    1. export_ledger reads the customer's invoices for the month   read routes/export.py:18
    2. it runs one payments query for each invoice                 read routes/export.py:22
    3. one customer has about 4,000 invoices a month               read docs/specs/ledger-export.md:146
  Fix: one query with invoice_id = ANY(%s) for the whole export.

scale · routes/refunds.py:23 in create_refund
  create_refund reads the refund total and then inserts a refund, with no lock and no constraint.
  Overlap: gunicorn runs 4 workers (OVERVIEW.md:14)
  Failing case: two £300 refund requests for the £300 payment P-1042 at the same moment
    both pass the check, and £600 goes back.
    1. gunicorn runs 4 workers                                             read OVERVIEW.md:14
    2. create_refund sums the refunds for P-1042, then inserts a new one   read routes/refunds.py:15
    3. no lock, constraint or transaction covers the sum and the insert    read routes/refunds.py:12
    4. two requests for P-1042 run in two workers at the same moment       guessed
  Fix: one UPDATE whose WHERE clause checks that the refunds stay within the total.

coverage · invoice_api/auth.py:22 in is_admin
  is_admin() changed and no test changed.
    1. is_admin now calls role.lower()          read invoice_api/auth.py:22
    2. no test file changed in the diff         read git diff --name-only main...HEAD
    3. no test calls is_admin with "Admin"      read grep -rn is_admin tests/
  Fix: a test for the new roles-lookup-fails path.

Worth a look   3 smells, not fixed, does not block /ship
  possible long function · routes/export.py:9 in export_ledger
    70 lines; the other 4 functions in this file have a median of 12     read routes/export.py:1
  possible copied logic · exporters/csv_export.py:14 in format_total
    the same three GBP rounding steps as exporters/pdf_export.py:22      read exporters/pdf_export.py:22
  possible long parameter list · invoice_api/payments.py:31 in refund_invoice
    7 parameters; the other functions in this file have a median of 2    read invoice_api/payments.py:31

Needs validation   1 lead, not fixed, does not block /ship
  correctness · plugins/zuko/scripts/lib/program.py:41 in argv
    Lead: On Windows, argv finds no git.exe when PATHEXT lists its extensions in lower case.
    Unknown: whether PATHEXT on Windows lists .EXE in upper case
    Check: in Git Bash on Windows, run `cmd //c echo %PATHEXT%`

Not checked
  A02 no config or deployment file changed
  ...
```

The raw count includes each lead. The Findings line names the leads that
hold, such as `Findings   5 raw, 2 survived · 1 lead needs validation`, and
the Needs validation part lists them after the findings. With no lead that
holds, both stay out. The Needs validation part has the `LEAD` claim, the
`UNKNOWN` and the `CHECK`, never the `TRACE`.

The `Smells` line reads `Smells     N raw, M confirmed`. With no confirmed
smell, it reads `Smells     none in the changed code`, and the Worth a look
part stays out. The Worth a look part lists the confirmed smells, largest
`COVERS` first. Each smell gives its `WHY`, with the read mark in the column
that the steps use. When `/review` stops at five confirmed, the part ends
`N more not checked`, such as `2 more not checked`.

Each finding gives what is wrong in one sentence, the concrete failing case
followed by its numbered steps, `file:line` with its symbol, and the fix.
Each step is marked read or guessed (D200). A scale finding prints its `Load:`
line, or its `Overlap:` line for a race, right after the claim, with the quote
and its `file:line`. `(deleted)` or `(caller)` goes after
the symbol when `CHANGE` is deleted or caller. A raised severity adds a
`raised:` line naming the commit and its subject. Security findings come first,
critical to low. Then correctness, scale, coverage, decisions and quality, in
that order.

Every finding that the report keeps prints all of its steps, in every
category, also a scale or a coverage finding, and also one kept because its
verifier cited no defence: under its failing case, or under its claim when it
has no failing case line. The Needs validation part, the spec's `## Review`
lines and the PR body never show steps or marks.

The `Findings` line says how many raw findings there were and how many
survived — that number is how the user knows the filter is working.

A diff that touches no category prints
`Security   no category checked — the diff changes README.md only`, naming
what it does change. Nothing survived and no lead holds →
`Findings   7 raw, 0 survived — clean`. A run whose only survivor is a lead
prints `Findings   3 raw, 0 survived · 1 lead needs validation`.
A clean review is a real outcome, not a failure to look hard enough.

The `Scale` line has one of three forms, from the reviewer's `SCALE:` line:

```
Scale      checked against docs/specs/ledger-export.md:146
Scale      no Load row, so each pattern is a lead
Scale      not checked, the diff adds no loop over data, no check-then-write and no state that grows
```

A scale lead goes under Needs validation, the same as every other lead, and
never blocks `/ship`.

Fix what survived without asking, whatever its severity — verification
already confirmed it, and severity sets the order, not whether it is fixed. A
fix that changes something the user approved in the spec (an interface, a
message, the scope) is applied too. Edit the spec to match, and add a row, as
`ledger.md` › "Deciding alone" says. Fix each finding test-first where a test
can catch it, one commit per finding, then re-run the full suite and the e2e
test, and confirm green. A coverage finding is fixed like any other: its fix
is a test. Rewrite the spec's `## Brief` to match, as `brief.md` › "The brief at the top of a doc" says. Commit
it with the fixes.

Never fix a lead. Its `UNKNOWN` decides whether there is a defect, and only
the user can settle it. A lead never blocks `/ship` (D136).

Never fix a smell. A smell never blocks `/ship`. The spec's `## Review` lines
and the PR body never name a smell (D203).

A Decisions finding is fixed by changing the code to obey the entry. Add a
row, as `ledger.md` › "Deciding alone" says, with "supersede the entry
through `/spec`" as the other choice. `/review` never edits `DECISIONS.md`.

After the fixes, write the result into the spec, just above `## Open items`.
The ship gate and the PR body read it. Add a `## Review` heading when the spec
has none. Under it, add one line for this run, then one line for each fix,
then one line for each lead that holds:

```markdown
## Review

2026-10-13 · 7 raw findings, 4 survived, 4 fixed, 1 lead needs validation.

- A01 Broken Access Control · `routes/export.py:14` · put back `@login_required` on `export_ledger` · `9c1d2e3`
- coverage · `invoice_api/auth.py:22` · a test for the roles-lookup-fails path · `e02b9f6`
- needs validation · `plugins/zuko/scripts/lib/program.py:41` · whether PATHEXT on Windows lists .EXE in upper case · in Git Bash on Windows, run `cmd //c echo %PATHEXT%`
```

A fix line has four parts: the category, `file:line`, the fix in a few words,
and the fix commit. A scale fix line has the category `scale`. A lead line
has four parts: `needs validation`,
`file:line`, the `UNKNOWN` and the `CHECK`. It has no commit. With leads, the
run line ends with their count, such as
`2026-10-13 · 7 raw findings, 4 survived, 4 fixed, 1 lead needs validation.`
A clean run writes one line:
`2026-10-14 · 3 raw findings, 0 survived. Clean.` A run whose only survivor
is a lead is not clean. It writes
`3 raw findings, 0 survived, 1 lead needs validation.` after the date, then
its lead line. A second run adds its lines
below the first. Do not change or remove a line. Do not put a brace pair,
`TODO` or `[TBD]` in a line: the ship gate reads each one as a blank. Name the
thing in other words, such as "a leftover to-do note". Commit the spec as
`docs(spec): record the review of {slice}`.

Capture recurring findings to `docs/learnings/` silently — the third time the
same class of bug appears, it is a lesson, not a coincidence.

Say `/ship` is next.
