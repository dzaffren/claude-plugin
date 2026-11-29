# ste-dictionary

**Version:** v1 · **Status:** Refined · **Type:** Enhancement · **Project type:** CLI/Library

**Shape doc:** docs/specs/goal-thread/shape.md
**Depends on:** plain-words

The word check also reads the user's own STE words file, kept outside the repo, and flags each word that STE does not approve. A keep list in `voice.md` lets software words such as "commit" through.

**Goal (from the shape):** you keep each idea's goal in sight from `/shape` to `/ship`, and you understand every zuko reply well enough to decide. This slice adds to Done when point 3: the word check passes on each shape and spec.

## Problem

The word check from plain-words knows only the 13 rows that zuko keeps in `voice.md`. zuko follows the STE writing rules, but no script knows which words STE approves. A shape can say "commence", "ensure" or "approximately", and nothing flags it.

STE cannot go into the repo. The repo is public, and the standard warns against copies passed on through other sites. So the user keeps a private copy, and the check reads it from the user's home folder.

No STE copy is on this machine today (searched 2026-11-29). The user gets the PDF from ASD, and Claude makes the words file from it once (O3).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | yes: the file format and keep list in `voice.md`, `words.py` reading the file, and the missing-file message |
| One e2e test walks it         | yes: put a words file in a scratch home, save a spec with "commence" and "commit", see one finding, fix it, see none |
| Worth shipping alone          | yes, from the day the words file exists. Before that, only the missing-file message shows (O7) |
| Fits (≤5 scenarios, ≤2 areas) | yes: 5 scenarios, `references/voice.md` and `scripts/` |

**Path:** full. The slice adds a file contract outside the repo and a new message.

## Flow

```mermaid
flowchart LR
    P["ASD-STE100 PDF"] -- "Claude converts it once" --> F["~/.config/zuko/ste-words.tsv"]
    F -- "not-approved word, STE swap" --> W["words.py check"]
    K["voice.md keep list"] -- "software words that pass" --> W
    C[Claude] -- "saves docs/specs/refund-export.md" --> W
    W -- "line 12: 'commence' is not STE. Write 'start'." --> C
```

Claude turns the user's STE PDF into a words file once. After that, each save of a shape or spec runs the check against that file and the keep list. Claude gets one line for each word to fix.

## Acceptance criteria

```gherkin
Scenario: A word that STE does not approve gets its STE swap
  Given ~/.config/zuko/ste-words.tsv has the row "commence" and "start"
  When Claude saves docs/specs/refund-export.md with line 12 "The export will commence at 02:00."
  Then the check tells Claude: line 12: "commence" is not STE. Write "start".
  And a save with "The export will start at 02:00." gets no message

Scenario: A software word on the keep list passes
  Given ste-words.tsv has the row "commit" and "send"
  And the keep list in voice.md has "commit"
  When Claude saves docs/specs/refund-export.md with line 30 "Commit the fix to the branch."
  Then the check says nothing about "commit"

Scenario: The zuko word list wins when both lists have the word
  Given voice.md swaps "prior to" for "before"
  And ste-words.tsv also has the row "prior to" and "before"
  When Claude saves a spec with line 8 "Run the tests prior to the merge."
  Then the check gives one finding for line 8, from the zuko word list

Scenario: No words file means the zuko word list runs alone, and the user is told
  Given no file at ~/.config/zuko/ste-words.tsv
  When a session starts in a zuko repo
  Then the session start prints "STE words file: none at ~/.config/zuko/ste-words.tsv. The zuko word list runs alone."
  And a save with "commence" gets no message, while a save with "prior to" still gets its swap

Scenario: A broken words file stops the check, and never passes
  Given ~/.config/zuko/ste-words.tsv exists with 1,412 lines and none has two columns
  When Claude saves docs/specs/refund-export.md
  Then the check exits 2 with "Word check could not run: ~/.config/zuko/ste-words.tsv has no word rows."
```

## Scope

**In:**

- The check reads `~/.config/zuko/ste-words.tsv` on every OS (O1). Each row has two columns: a word that STE does not approve, then the STE word to write instead.
- The check flags only words that STE does not approve in any sense (O4). A word that STE approves as one part of speech passes, because a script cannot tell the part of speech.
- A keep list in `voice.md`, next to the word list. A software word on it always passes the STE check (O2). The user adds a word with one row. It starts with: commit, merge, push, pull, branch, rebase, deploy, tag, hook.
- The zuko word list wins when both lists have a word. The check then gives one finding, with the zuko swap.
- `voice.md` says what the words file holds and where it goes. It also says how to ask Claude to make it from the PDF (O6).
- The STE check reads the same lines and skips the same text as the zuko word list: only the lines this work added, never code, quotes, headings or the Glossary.
- A missing file: one line at session start, and the zuko word list runs alone (O5).
- A file that exists but has no word rows: the check exits 2 with the reason, as plain-words does for a missing word list.

**Out:**

- The STE copy, and the words file made from it. They stay outside the repo, as the shape says.
- Reading the PDF on each check. The user chose a words file (O3).
- A flag on each word that is not on the STE approved list. Too noisy: every file name and tool name would fail (O4).
- Parts of speech. A script cannot tell "test" the noun from "test" the verb.
- A check on terminal replies. A script cannot see a reply, as the shape says.

## Interface

The slice has three readers. Claude reads the check's messages, the user reads the session start line, and the user edits the words file and the keep list.

```mermaid
flowchart LR
    F["~/.config/zuko/ste-words.tsv"] -- "word TAB write instead" --> W["words.py check"]
    K["voice.md ## Keep list"] -- "words that pass" --> W
    V["voice.md ## Word list"] -- "zuko words, which win" --> W
    W -- "line 12: not an STE word" --> M["after-save and Stop messages"]
    F -- "found, count, or none" --> S["session start line"]
    M -- "fix these lines" --> C[Claude]
    S -- "is the STE check on?" --> U[User]
```

The words file, the keep list and the zuko word list feed the check. The check sends each finding to Claude. The session start line tells the user if the STE part of the check is on.

### The words file

A text file at `~/.config/zuko/ste-words.tsv`, on every OS. Each line holds one word that STE does not approve, a tab, and the STE word to write instead. The file is UTF-8.

```text
# ASD-STE100 Issue 9: words that STE does not approve. Private copy, never commit it.
commence	start
ensure	make sure
approximately	about
```

- A line that starts with `#` and a blank line are skipped.
- Columns after the second are skipped, so a note such as a page number can stay.
- A line with fewer than two columns is skipped. The file fails only when no line has two columns.
- Each word matches as a whole word, in any case, plural allowed, as in the zuko word list.

### The keep list

A new `## Keep list` section in `references/voice.md`, after `## Word list`. A word in it always passes the STE check. The zuko word list still checks it.

```markdown
## Keep list

Software words that STE does not approve, which zuko keeps. The STE check
never flags them. The user adds a word with one new row.

| Word    |
| ------- |
| commit  |
| merge   |
| push    |
| pull    |
| branch  |
| rebase  |
| deploy  |
| tag     |
| hook    |
```

The same section tells the user how to make the words file:

```text
Get ASD-STE100 from ASD. Then ask Claude: "Read my STE PDF, and write each
word that STE does not approve, with its STE word, to
~/.config/zuko/ste-words.tsv." Keep the file outside every repo.
```

### The messages Claude sees

A finding from the words file has its own line in the after-save message:

```text
Word check: docs/specs/refund-export.md
- line 12: "commence" is not an STE word. Write "start".
- line 8: "prior to" is a hard word. Write "before".
Fix these lines now. The check reads only the lines that this work added.
```

The Stop hook adds the same lines to its "Spec gate check failed:" list, as it does for the zuko word list.

When the words file exists but cannot be used, the check fails closed. It exits 2, and the save gets one of these:

```text
Word check could not run: ~/.config/zuko/ste-words.tsv has no word rows.
Word check could not run: cannot read ~/.config/zuko/ste-words.tsv: Permission denied.
```

### The session start line

One line at each session start in a repo, with three forms:

```text
STE words file: 1,412 words from ~/.config/zuko/ste-words.tsv, 9 kept.
STE words file: none at ~/.config/zuko/ste-words.tsv. The zuko word list runs alone.
STE words file: ~/.config/zuko/ste-words.tsv has no word rows. Each save of a shape or spec stops until it is fixed.
```

The count shows that the check read the file (O8).

## Technical plan

### Approach

`words.py` gets a second word source. It reads the words file from the user's home, drops each row whose word is on the keep list or the zuko word list, and checks the rest with the same line walk. A new session start hook calls a new `status` command in the same script. `check-words.sh` and `verify-gates.sh` do not change, because they already print each finding and each failure that `words.py` gives.

Relies on: the word check reads only the lines this work added, after each save and at Stop (D178), the word list is a table in `voice.md` that the check reads (D180), the Stop hooks judge only the docs this work touched (D35), scripts read and write UTF-8 with LF (D98, D99), and the entries drafted below (D190, D191).

```mermaid
flowchart TB
    subgraph home["user's home"]
        F["~/.config/zuko/ste-words.tsv"]
    end
    subgraph plugin["plugins/zuko"]
        V["references/voice.md"]
        W["lib/words.py"]
        CW["check-words.sh"]
        VG["verify-gates.sh"]
        LS["load-ste-words.sh"]
    end
    F -- "rows: word TAB write instead" --> W
    V -- "## Word list, ## Keep list" --> W
    CW -- "check project file" --> W
    VG -- "check project docs" --> W
    LS -- "status" --> W
    W -- "one session start line" --> LS
```

`words.py` is the only part that reads the words file. The two save hooks and the new session hook call it, and nothing else changes.

```mermaid
sequenceDiagram
    participant C as Claude
    participant H as check-words.sh
    participant W as words.py
    participant V as voice.md
    participant F as ste-words.tsv
    C->>H: Edit docs/specs/refund-export.md
    H->>W: check project file
    W->>V: read ## Word list and ## Keep list
    W->>F: read rows, if the file exists
    W->>W: drop kept and zuko words, compile each pattern once
    W-->>H: path TAB 12 TAB "commence" is not an STE word...
    H-->>C: stderr message, exit 2
```

Here is one real save, step by step:

1. Claude saves `docs/specs/refund-export.md` with line 12 "The export will commence at 02:00."
2. `check-words.sh` gives the path to `words.py check`.
3. `words.py` reads 13 zuko words and 9 kept words from `voice.md`, then 1,412 rows from the words file.
4. It drops the rows for kept words such as "commit", and for words that the zuko list already has, such as "prior to".
5. It walks the added lines, and line 12 matches "commence".
6. Claude gets "line 12: "commence" is not an STE word. Write "start"." and fixes the line.

It is like a spell checker with two dictionaries: the house dictionary wins, and the keep list is the "ignore this word" button. The comparison stops working at meaning: a spell checker knows nothing of meaning, and this check cannot tell a noun from a verb (O4).

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/lib/words.py:51` | Add `STE = "~/.config/zuko/ste-words.tsv"`, read through `os.path.expanduser`, as `strix.py:76` reads its config. A new `ste_words()` returns `[]` when the file is missing. It raises `Unreadable` with the Interface text when the file cannot be read or has no row with two columns. It skips `#` lines, blank lines and extra columns. | Scenarios 1, 4, 5 |
| `plugins/zuko/scripts/lib/words.py:74` | `word_list()` also reads the `## Keep list` table (one `Word` column). A new `all_words()` joins the zuko rows and the STE rows, kind `ste`. It drops an STE row whose word, in lower case, is a kept word or a zuko word. Each row carries its pattern, compiled once by `glossary.use`. | Scenarios 2, 3, and the 40 s save in Risks |
| `plugins/zuko/scripts/lib/words.py:59` | `MESSAGE["ste"] = '"%s" is not an STE word. Write "%s".'` | Scenario 1 |
| `plugins/zuko/scripts/lib/words.py:177` | `findings()` uses the compiled pattern of each row. It skips an STE match inside the span of a zuko-list match, so "prior" never doubles "prior to". | Scenario 3 |
| `plugins/zuko/scripts/lib/words.py:209` | A new `status` command prints one of the three session start lines from the Interface section, with the count as `1,412`. It always exits 0. | Scenario 4 (O8) |
| `plugins/zuko/scripts/load-ste-words.sh` | New SessionStart hook, as `load-decisions.sh` is built. It prints the line from `words.py status`. When Python fails, it prints "STE words file: the status check could not run." It never blocks a session. | Scenario 4 |
| `plugins/zuko/hooks/hooks.json:115` | A fifth SessionStart hook after `load-decisions.sh`, for `load-ste-words.sh`. | Scenario 4 |
| `plugins/zuko/references/voice.md:46` | "It does not use the STE dictionary of approved words." becomes "zuko does not ship the STE dictionary. The word check reads the user's own copy, as the Keep list section says." | The new rule on the STE copy (D190) |
| `plugins/zuko/references/voice.md:131` | A new `## Keep list` section before `## Tone`: the text and the 9-row table from the Interface section, and how to make the words file. | Scenario 2 (O6) |
| `plugins/zuko/scripts/tests/test-words.sh` | New STE tests in a scratch home, with `HOME` and `USERPROFILE` set, as `test-e2e-strix-code.sh:133` sets them. | Scenarios 1 to 5 |
| `plugins/zuko/scripts/tests/test-load-ste-words.sh` | New. The three session start lines. | Scenario 4 (O8) |
| `plugins/zuko/scripts/tests/test-ste-voice.sh:21` | Check the new sentence, and that `## Keep list` has a `Word` table. | The new rule on the STE copy (D190) |
| `plugins/zuko/scripts/tests/test-e2e-ste-dictionary.sh` | New e2e test. | All |

Reusing: `glossary.use` for the whole-word match, `Unreadable` and the `could not run` path that `check-words.sh` and `verify-gates.sh` already print, `cells()` for the keep list table, the line walk in `readable()` and `added_lines()` as they are, and `run.sh`'s `expect_exit`, `expect_match` and `expect_no_match`.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `ste_words()` and the `ste` kind | Scenario 1: a second word source with its own message. |
| The `## Keep list` table | Scenario 2, and the answer on software words (O2). |
| A pattern compiled once for each row | A save of `plain-words.md` (327 lines) against 1,412 words took 39.6 s without it and 0.8 s with it (measured 2026-11-29, with made-up words). |
| `words.py status` and `load-ste-words.sh` | Scenario 4, and the found line (O8). A session hook cannot reach the check any other way. |

No config option and no new dependency. The path is fixed (O1).

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One read of a file of about 1,500 lines for each save of a shape or spec, and once at session start. 0.8 s for a new 327-line spec, less for an edit, because only added lines are walked. |
| **Breaks first**     | A words file ten times larger, 14,000 rows, would take about 8 s for a new spec. The fix then is one combined pattern for all STE rows: 0.08 s in the same test. |
| **Security surface** | The hooks read one file in the user's home, never from the repo, so a repo cannot plant words. Each word goes into a pattern through `re.escape`. The check stores nothing and reads no secret. |
| **Proof it works**   | The session start line "STE words file: 1,412 words from ~/.config/zuko/ste-words.tsv, 9 kept." and an after-save line with "is not an STE word". |
| **Rollout**          | Ships in the next zuko release, with no flag. With no words file, the check behaves as it does today. Rollback: move the words file away, or revert the commit. |

### Test plan

Each test runs in a scratch git repo with a `main` branch and a work branch, and a scratch home with `HOME` and `USERPROFILE` set. No test reads the user's real words file. Each fixture holds a few common words, never a copy of the dictionary.

| Scenario | Test | Command |
| -------- | ---- | ------- |
| 1. A word that STE does not approve | `test-words.sh`: "commence" gives its STE swap, and "start" gives no message | `bash plugins/zuko/scripts/tests/run.sh test-words` |
| 2. A kept software word | `test-words.sh`: "commit" in the words file and on the keep list gives no message | same |
| 3. The zuko word list wins | `test-words.sh`: "prior to" in both lists gives one finding, the zuko one. An STE row "prior" gives no second finding | same |
| 4. No words file | `test-load-ste-words.sh`: the "none at" line. `test-words.sh`: "commence" passes and "prior to" still fails | `bash plugins/zuko/scripts/tests/run.sh test-load-ste-words` |
| 4. The found line (O8) | `test-load-ste-words.sh`: a 3-row file and the real keep list print "3 words from ..., 9 kept." | same |
| 5. A broken words file | `test-words.sh`: a file of one-column lines exits 2 with "has no word rows". `test-load-ste-words.sh`: the third line | both |
| Skipped lines | `test-words.sh`: a `#` line, a blank line and a third column add no row and no error | `bash plugins/zuko/scripts/tests/run.sh test-words` |
| Speed | `test-words.sh`: a new 300-line spec against 1,500 made-up rows finishes in under 10 s | same |

**E2E:** `test-e2e-ste-dictionary.sh`. It writes a scratch `~/.config/zuko/ste-words.tsv` with "commence", "commit" and "prior to". It pipes a real PostToolUse JSON to `check-words.sh` for a new `docs/specs/refund-export.md` with line 12 "The export will commence at 02:00." and a line "Commit the fix to the branch.". It expects exit 2, one line 12 message and nothing about "commit". It rewrites line 12 with "start", runs the hook again, and expects exit 0 and no output. Then it runs `load-ste-words.sh` and expects the found line. It reads the real `references/voice.md`. Run it with `bash plugins/zuko/scripts/tests/run.sh test-e2e-ste-dictionary`.

The whole suite: `bash plugins/zuko/scripts/tests/run.sh`.

### Chunks

`Single chunk`. Every hook and test reads the output of `words.py`.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| A save is slow when each row builds its pattern again: 39.6 s for one new spec. | Each pattern is compiled once. The speed test fails if a later change brings the slow path back. |
| On Windows, Python finds the home folder through `USERPROFILE`, not the `HOME` of Git Bash. A user who moved `HOME` gets the "none at" line. | The session start line names the path, so the user sees which home was read. The tests set both, as the Strix tests do. |
| The four goal-thread slices already draft their own decisions (D181 to D189). If this slice is built first, its numbers leave a gap. | `/build` checks the highest number in `DECISIONS.md` and renumbers the two entries when they would not be next. |
| A common word in the words file, such as "land", flags too many lines. | The user adds the word to the keep list, or deletes the row. |

### Decisions to record

```markdown
## D190 · 2026-11-29 · The word check also reads the user's own STE words file at ~/.config/zuko/ste-words.tsv, and zuko ships no STE words

Why: zuko writes to the ASD-STE100 writing rules, and a project's own writing rules win, as D37 said. D37 left out the STE dictionary because the repo had no copy. The repo is public and the standard warns against copies passed on through other sites, so the copy stays in the user's home. A words file of words that STE does not approve, each with its STE swap, fits the word check that D178 added.
Rejected: the STE dictionary in the repo (public repo, goal-thread shape), the AGPL word list from PyPI (license clash with MIT), reading the PDF on each check (an untested layout parse and a poppler dependency, O3), a path in an environment variable (must be set in every shell, O1), a flag on each word that is not on the approved list (every file name and tool name fails, O4).
Supersedes: D37
Source: specs/ste-dictionary.md
Status: active

## D191 · 2026-11-29 · Software words pass the STE check through a keep list in voice.md

Why: STE does not approve some words that every zuko doc needs, such as "commit" and "merge" (goal-thread shape O19). A table beside the word list keeps them in one place that the user edits with one row, as D180 does for the word list.
Rejected: a pass for a word in backticks only (plain prose "commit" still fails), no special rule (each software word is rewritten or quoted, O2).
Source: specs/ste-dictionary.md
Status: active
```

## Open items

| ID  | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1  | Where does the user's STE copy live, so that the gate can find it? (from shape O18) | question | shape | user | Resolved | One fixed path on every OS: `~/.config/zuko/ste-words.tsv`. 2026-11-29 |
| O2  | STE probably lacks software words such as commit and merge. How does the gate treat them? (from shape O19) | question | shape | user | Resolved | A keep list in `voice.md`. A word on it always passes the STE check. 2026-11-29 |
| O3  | No STE copy is on this machine, and the STE dictionary comes as a PDF. What file does the check read? | question | spec p1 | user | Resolved | A words file outside the repo, one row for each word that STE does not approve, with its STE swap. Claude makes it from the PDF once. 2026-11-29 |
| O4  | Does the check flag the words that STE does not approve, or every word that is not on the approved list? | question | spec p1 | user | Resolved | Only words that STE does not approve in any sense, with the STE swap. 2026-11-29 |
| O5  | When the words file is missing, what does the user see? | question | spec p1 | user | Resolved | One line at session start: "STE words file: none at ~/.config/zuko/ste-words.tsv. The zuko word list runs alone." 2026-11-29 |
| O6  | Is making the words file from the PDF a zuko step? | question | spec p1 | user | Resolved | No. `voice.md` says what the file holds. The user asks Claude once to read the PDF and write the file. 2026-11-29 |
| O7  | Until the user makes the words file, this slice changes only the missing-file message. | flag | spec p1 | user | Accepted risk | The user has no PDF yet. Build now, and the check starts the day the file exists. 2026-11-29 |
| O8  | Does the session start line also show when the words file is found, with its word count? | question | spec p2 | user | Resolved | Yes. The found line gives the word count and the kept count. 2026-11-29 |

_Never delete this section or its rows. See references/ledger.md._

## Glossary

- **STE** — ASD-STE100, Simplified Technical English: writing rules and a dictionary of approved words.
- **ASD** — the European aerospace and defence association, which publishes STE.
- **words file** — the user's private file of words that STE does not approve, each with its STE swap.
- **keep list** — software words in `voice.md` that pass the STE check.
- **TSV** — a text file with one row on each line and a tab between the columns.
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
- **slice** — one piece of work that ships alone, from the plan to a merged PR.
