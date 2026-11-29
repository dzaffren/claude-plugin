# ste-dictionary

**Version:** v1 · **Status:** Draft · **Type:** Enhancement · **Project type:** CLI/Library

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
| O8  | Does the session start line also show when the words file is found, with its word count? | question | spec p2 | user | Open | — |

_Never delete this section or its rows. See references/ledger.md._

## Glossary

- **STE** — ASD-STE100, Simplified Technical English: writing rules and a dictionary of approved words.
- **ASD** — the European aerospace and defence association, which publishes STE.
- **words file** — the user's private file of words that STE does not approve, each with its STE swap.
- **keep list** — software words in `voice.md` that pass the STE check.
- **TSV** — a text file with one row on each line and a tab between the columns.
- **e2e** — end-to-end: one test that walks the whole slice as a user would.
- **slice** — one piece of work that ships alone, from the plan to a merged PR.
