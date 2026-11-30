# rm-home-forms

**Version:** v1 · **Status:** Built · **Type:** Bug · **Project type:** CLI/Library

**Shape doc:** docs/specs/strix-findings/shape.md
**Depends on:** None

The rm guard blocks a recursive delete of the home folder or `/` in the forms that the v2.8.0 pentest got past it: `${HOME:?}`, a brace such as `{/,}`, and a glob in a middle part such as `/h*/someuser`. Today each form deletes the folder with no block.

## Brief

_Updated 2026-11-30 by /review rm-home-forms, after your answer to add two forms (O6)._

**Where we are**

- Reviewed: 5 raw findings, 1 survived and fixed. The guard reads a bash bracket such as `[^x]` as one character.
- Added at your word (O6): a `${HOME...}` default with its own braces, and a sequence brace such as `{T..V}`.
- The full suite passes: 4884 passed, 0 failed. On 11,900 paths, no block of the old guard is lost.

**Your call**

- The one-letter drive rule stays next to the new glob match (O5). Undo: drop `len(folded[0]) == 1` in `protected_path`.

**Next:** `/ship rm-home-forms`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

zuko's guards stop every command that the v2.8.0 pentest showed slips past them.

Done when:

1. **Each bypass blocked.** Each command in the v2.8.0 report's Findings and Needs validation, except N1, has a test that runs the real hook and gets a block. _This slice completes it._
2. **Safe commands still pass.** The release step's own commands and the whole suite pass on each slice's branch. _This slice completes it._
3. **Next pentest clean.** The v2.9.0 report and its Strix run list none of these commands again.

## Problem

`protected_path` in `git-command.py:1085` reads a home folder only as `~`, `~NAME`, `$HOME` or `${HOME}`. It judges a glob only when it is the whole last part of a path. On 2026-11-30, the v2.8.0 pentest sent `rm -rf ${HOME:-x}`, `rm -rf ${HOME:?}`, `rm -rf {/,}`, `rm -rf $HOME/{.,}*` and `rm -rf /h*/someuser` through `block-dangerous.sh`, and each one exited 0. Bash then expands each one to the home folder or `/` (report rows P1, P2 and S5).

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | Yes. The parser's rm check, and the hook that calls it. |
| One e2e test walks it         | Yes. `test-block-dangerous.sh` feeds the real hook a payload for each form. |
| Worth shipping alone          | Yes. It closes a home-folder delete in every session. |
| Fits (≤5 scenarios, ≤2 areas) | Yes. 5 scenarios, one area: the rm guard. |

**Path:** short route (light path). A bug fix in one function and its caller, with no new interface. Pause 2 is skipped, and pauses 1 and 3 are one stop.

## Flow

```mermaid
flowchart LR
    C["Claude"] -- "rm -rf ${HOME:?}" --> H["block-dangerous.sh"]
    H -- "command text" --> P["git-command.py --rm"]
    P -- "each path, braces expanded" --> J["protected_path"]
    J -- "home, / or one level under /" --> B["exit 1: Blocked"]
    J -- "a deeper path" --> A["exit 0: rm runs"]
```

The hook gives the command to the parser. The parser expands each rm path as bash would, and blocks when one result is protected.

## Acceptance criteria

```gherkin
Scenario: a ${HOME...} form is the home folder
  Given a Claude session in /home/jane/projects/shop
  When Claude runs "rm -rf ${HOME:-x}", "rm -rf ${HOME:?}" or "rm -rf ${HOME%/}"
  Then block-dangerous.sh exits 2 with "Blocked: recursive delete of a top-level or home path."

Scenario: a brace is judged as the words bash makes of it
  Given the same session
  When Claude runs "rm -rf {/,}", "rm -rf $HOME/{.,}*" or "rm -rf {/usr,/tmp/x}"
  Then the hook exits 2 with "Blocked: recursive delete of a top-level or home path."

Scenario: a glob in a middle part that can match home or Users
  Given the same session
  When Claude runs "rm -rf /h*/someuser", "rm -rf /*/jane" or "rm -rf /c/U*/jane"
  Then the hook exits 2 with "Blocked: recursive delete of a top-level or home path."

Scenario: a deep path with a brace or a glob still passes
  Given the same session
  When Claude runs "rm -rf ./build/{1,2}", "rm -rf /tmp/zuko-{1,2}", "rm -rf /tmp*/build", "rm -rf ${HOMEDIR}/x" or "find . -name dist -exec rm -rf {} +"
  Then the hook exits 0

Scenario: every rm form that passed or failed before still does
  Given test-block-dangerous.sh with its rm cases from rm-forms
  When the suite runs
  Then each blocked form is still blocked, and each safe form still passes
```

## Scope

**In:**

- A home folder is `~`, `~NAME`, `$HOME`, and `${HOME` followed by `}` or by any operator, such as `${HOME:-x}`, `${HOME:?}` or `${HOME%/}` (O1). A default with its own braces, such as `${HOME:-${TMPDIR}}`, counts too (O6). A word such as `${HOMEDIR}` is another variable, and is not judged.
- A brace in an rm path is expanded as bash expands it: a comma list, with nesting, such as `{/,}` or `{/usr,/tmp/x}`, and a number or letter sequence, such as `{T..V}` or `{01..12}`. Each word that it makes is judged (O2, O6). Any other brace, such as `{}`, stays a word.
- A glob part before the last part is protected when it can match `home` or `Users` with case ignored, or one drive letter in the `/<drive>/Users/NAME` form (O3).
- A quoted brace, such as `"{/,}"`, is judged as if bash expands it (O4).

**Out:**

- A variable other than `HOME`, and a relative path. These stay out, as the rm-forms spec decided (its O4).
- The other Strix rows. Each one is its own slice in the shape.

## Technical plan

### Approach

`rm_target` (`git-command.py:1117`) gives each rm path to a new `expansions(word)`, which returns the words that bash's brace expansion makes. Each word then goes to `protected_path`. In `protected_path`, the home regex takes any `${HOME` with an operator, and a new `could_be(part, names)` checks a glob part with `fnmatch` before the fold.

1. Claude runs `rm -rf $HOME/{.,}*` in `/home/jane/projects/shop`.
2. `block-dangerous.sh:90` gives the text to `git-command.py --rm`, and `rm_target` finds the path `$HOME/{.,}*`.
3. `expansions` gives `$HOME/.*` and `$HOME/*`.
4. `protected_path("$HOME/*")` drops the all-glob last part, finds nothing left under the home folder, and returns True.
5. The hook exits 2 with "Blocked: recursive delete of a top-level or home path."

**Like:** a mail room that opens each bundle and checks each letter in it, not only the label on the bundle.

**Where it stops:** a mail room sees the letters. The guard sees only the text before bash runs, so a variable that bash fills in later stays out of its view.

```mermaid
sequenceDiagram
    participant H as block-dangerous.sh
    participant R as rm_target
    participant E as expansions
    participant P as protected_path
    H->>R: tokens of the command
    R->>E: "$HOME/{.,}*"
    E-->>R: "$HOME/.*", "$HOME/*"
    R->>P: each word
    P-->>R: True for "$HOME/*"
    R-->>H: exit 1, then the hook blocks
```

Relies on: the rm guard blocks a recursive rm of `/`, a path one level under `/`, or a home dir (D158); the parsed rm check runs next to the raw regex, not in its place (D159); and the entries drafted below.

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/lib/git-command.py:1085` | `protected_path`: the home regex takes `${HOME` then `}`, or an operator from `:#%/^,@+=?-` and any text up to `}`. Before the fold, each glob part except the last calls `could_be`. A part that can match `home` or `users` as the first of two parts, or one letter then `users` as the first two of three, returns True. | Scenarios 1 and 3 |
| `plugins/zuko/scripts/lib/git-command.py` | New `expansions(word)`: the words that a bash comma brace makes, with nesting, and the word alone when it has no top-level comma. New `could_be(part, names)`: `fnmatch.fnmatchcase` on the lower-case part and each name. | Scenarios 2 and 3 |
| `plugins/zuko/scripts/lib/git-command.py:1137` | `rm_target` judges each word of `expansions(path)`. | Scenario 2 |
| `plugins/zuko/scripts/lib/git-command.py` | Added after the review (O6): `home_start(word)` counts the braces of a `${HOME...}` form up to its own `}`, in place of the home regex. `sequence(text)` makes the words of a sequence brace for `expansions`. | Scenarios 1 and 2 |
| `plugins/zuko/scripts/tests/test-block-dangerous.sh:1246` | Three `rm_blocked` groups for scenarios 1 to 3, and the safe forms of scenario 4 in the pass loop at `:1273`. | Scenarios 1 to 5 |

Reusing: `rm_target`, `protected_path`, the `rm_blocked` helper and the pass loop in `test-block-dangerous.sh`, and the hook's existing block message.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `expansions` | Scenario 2: `{/,}` and `$HOME/{.,}*` pass today. |
| `could_be` | Scenario 3: `/h*/someuser` passes today, and scenario 4 needs `/tmp*/build` to pass. |

No new file, option or dependency. `fnmatch` is in Python's standard library.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One brace walk for each rm path, in the hook that already runs on each Bash call. |
| **Breaks first**     | A brace with many lists makes many words: `{0,1}` ten times is 1,024 words. `expansions` stops at 256 words and blocks, as the parser blocks a command it cannot read. |
| **Security surface** | Claude Code gives the hook the command text. The parser reads it, runs nothing and stores nothing. |
| **Proof it works**   | "Blocked: recursive delete of a top-level or home path." for `rm -rf ${HOME:?}` in a real session. |
| **Rollout**          | The next zuko release, with no flag: hooks have no switch. Rollback: revert the commit. |

### Test plan

| Scenario | Test | Command | Point |
| -------- | ---- | ------- | ----- |
| 1. A `${HOME...}` form | `test-block-dangerous.sh`: `rm_blocked` with `${HOME:-x}`, `${HOME:?}`, `${HOME%/}` | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` | 1 |
| 2. A brace | `test-block-dangerous.sh`: `rm_blocked` with `{/,}`, `$HOME/{.,}*`, `{/usr,/tmp/x}`, `/{T..V}sers/jane` | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` | 1 |
| 3. A middle glob | `test-block-dangerous.sh`: `rm_blocked` with `/h*/someuser`, `/*/jane`, `/c/U*/jane` | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` | 1 |
| 4. Safe deep paths | `test-block-dangerous.sh`: the pass loop with the five safe forms | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` | 2 |
| 5. Old forms hold | the existing rm cases, and the whole suite | `bash plugins/zuko/scripts/tests/run.sh` | 2 |

**E2E:** `test-block-dangerous.sh`. It feeds the real `block-dangerous.sh` a PreToolUse payload for each form, as rm-forms did, and reads the exit code and the message.

### Chunks

`Single chunk`: the build does not split. All the code is in `git-command.py`, and all the tests are in `test-block-dangerous.sh`.

### Risks

- **A safe brace path is blocked.** `expansions` makes only words bash would make, and scenario 4 tests the safe forms. A false block shows the block message, and Claude can name the paths one at a time.
- **A brace bomb slows the hook.** The 256-word cap blocks it in well under a second.

### Decisions to record

Recorded as D195, D196.

## Review

2026-11-30 · 5 raw findings, 1 survived, 1 fixed.

- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:1128` · read a bash bracket such as `[^x]` or `[[:alpha:]]` as one character before the glob match · `bcda581`

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Which `${HOME...}` forms are the home folder? | question | spec p1 | user | Resolved | Each `${HOME` with `}` or an operator. A rare `${HOME:+x}` is a false block that costs nothing. 2026-11-30 |
| O2 | How is a brace judged? | question | spec p1 | user | Resolved | Expand it as bash does, and judge each word. 2026-11-30 |
| O3 | How is a glob in a middle part judged? | question | spec p1 | user | Resolved | Match it against `home`, `Users` and a drive letter, with case ignored. `/tmp*/build` passes. 2026-11-30 |
| O4 | Is a false block on a quoted brace such as `"{/,}"` acceptable? | question | spec p1 | user | Resolved | Yes. The guard errs toward blocking, and the parser keeps no quote information. 2026-11-30 |
| O5 | The plan matched a drive part with `could_be` and the letters a to z. The old rule blocked any one-character first part, such as `/1/Users/jane`, so the letters alone would let that path pass. | flag | build | user | Decided alone | Chose: keep the one-character rule, and add the glob match next to it. Other: letters only, which lets `/1/Users/jane` pass. Undo: drop `len(folded[0]) == 1` in `protected_path`. 2026-11-30 |
| O6 | The review found two more forms that bash expands to the home folder: a `${HOME...}` default with its own braces, such as `${HOME:-${TMPDIR}}`, and a sequence brace in a middle part, such as `/{T..V}sers/jane`. Its verifiers dropped both, because v2.7.0 had them too. Add them to this slice? | question | review | user | Resolved | Yes, add both, test-first. 2026-11-30 |

## Glossary

- **e2e** — an end-to-end test: it runs the real hook on a real command, not one function alone.
- **Pentest** — a test that attacks the code on purpose. `/release` runs one on each release.
- **Brace expansion** — bash turns `a{1,2}` into `a1 a2` before the command runs.
- **Glob** — a pattern such as `*` or `h*` that bash matches against file names.
- **Parameter expansion** — `${HOME:-x}` and the like: bash fills in the variable, with a rule after the colon or `%`.
- **fnmatch** — Python's glob matcher, which says whether a name fits a pattern.
