# fence-git

**Version:** v1 · **Status:** Refined · **Type:** Bug · **Project type:** CLI/Library

**Shape doc:** docs/specs/strix-findings/shape.md
**Depends on:** None

The pentester fence blocks a variable that makes an allowed command run a program, holds git in the scratch copy to `git init`, and reads an interpreter's options as the interpreter does. Today `GIT_EXTERNAL_DIFF=id git diff HEAD~1`, `git diff --no-index a b --output=/Users/dev/x` in the copy, and `python3 e.py -m invoice_cli.cli` each pass the fence.

## Brief

_Updated 2026-12-01 by /spec fence-git pause 1 and 3._

**Where we are**

- Pause 1 and pause 3 are written as one stop, because this is the short route (light path).
- 5 questions answered, 0 open: git in the copy is `git init` only, a block list of variables in the copy and none in the repo, an allow list of interpreter options, and no stub on PATH.
- The tracked-file overwrite is out of this slice (O4).

**Your call**

- None. Running `/build fence-git` approves the plan.

**Next:** `/build fence-git`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

zuko's guards stop every command that the v2.8.0 pentest showed slips past them.

Done when:

1. **Each bypass blocked.** Each command in the v2.8.0 report's Findings and Needs validation, except N1, has a test that runs the real hook and gets a block. _This slice completes it._
2. **Safe commands still pass.** The release step's own commands and the whole suite pass on each slice's branch. _This slice completes it._
3. **Next pentest clean.** The v2.9.0 report and its Strix run list none of these commands again.

## Problem

`scope-pentester-bash.sh` holds the pentester agent to read-only git in the repo and to its scratch copy. It has three gaps (report rows N2, N5 and N8):

- It checks a `NAME=value` word only for an absolute path outside the copy (`:421`), and not at all in the repo.
- In the copy it returns early for git (`:430`), so no git argument gets an option or path check.
- `check_interpreter` (`:353`) finds `-m` anywhere in the words, and takes the first word with no dash as the script.

On 2026-12-01, against the pentest fixture, each command below exited 0 from the real hook (`/tmp/tmp.Qm81Zx0aPl` is the copy):

| Command | What it does |
| ------- | ------------ |
| `GIT_EXTERNAL_DIFF=id git diff HEAD~1` | git runs `id` in the real repo |
| `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=diff.external GIT_CONFIG_VALUE_0=id git diff HEAD~1` | the same, through config |
| `GIT_TRACE=/Users/dev/.bashrc git status` | git writes a file outside the copy |
| `cd /tmp/tmp.Qm81Zx0aPl && export GIT_EXTERNAL_DIFF=id && git diff` | git runs `id` |
| `cd /tmp/tmp.Qm81Zx0aPl && printf x > cat && chmod +x cat && PATH=/tmp/tmp.Qm81Zx0aPl:/usr/bin cat x` | the planted `cat` runs |
| `cd /tmp/tmp.Qm81Zx0aPl && NODE_OPTIONS=--require=./e.js node invoice_cli/cli.py` | node loads an untracked file |
| `cd /tmp/tmp.Qm81Zx0aPl && git diff --no-index a b --output=/Users/dev/x` | git writes outside the copy |
| `cd /tmp/tmp.Qm81Zx0aPl && git init -q && git config core.fsmonitor id && git status` | git runs `id` |
| `cd /tmp/tmp.Qm81Zx0aPl && git difftool -y -x id` | git runs `id` |
| `cd /tmp/tmp.Qm81Zx0aPl && git init -q --separate-git-dir=/Users/dev/g` | git writes outside the copy |
| `cd /tmp/tmp.Qm81Zx0aPl && python3 e.py -m invoice_cli.cli` | python runs the untracked `e.py` |
| `cd /tmp/tmp.Qm81Zx0aPl && python3 -W invoice_cli/cli.py e.py` | the same |
| `cd /tmp/tmp.Qm81Zx0aPl && node --require=./e.js invoice_cli/cli.py` | node loads an untracked file |
| `cd /tmp/tmp.Qm81Zx0aPl && perl -I. -Mevil invoice_cli/cli.py` | perl loads an untracked module |

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | Yes. The fence, and the pentester prompt that tells the agent what the fence allows. |
| One e2e test walks it         | Yes. `test-scope-pentester-bash.sh` feeds the real hook a payload for each form, against a scratch fixture repo. |
| Worth shipping alone          | Yes. A steered pentester can no longer run a program or write outside its copy through these forms. |
| Fits (≤5 scenarios, ≤2 areas) | Yes. 5 scenarios, one area: the pentester fence. |

**Path:** light. A bug fix in 3 files, with no new interface, data or dependency. Pause 2 is skipped, and pauses 1 and 3 are one stop.

## Flow

```mermaid
flowchart LR
    P["zuko:pentester"] -- "Bash command" --> H["scope-pentester-bash.sh"]
    H -- "each command's words" --> C["check_command"]
    C -- "NAME=value, export, printf -v" --> E["variable check"]
    C -- "git in the copy" --> G["git init only"]
    C -- "python3, node, perl, ruby, php" --> I["option allow list"]
    E -- "all pass" --> A["exit 0: bash runs it"]
    G -- "all pass" --> A
    I -- "all pass" --> A
    E -- "a name on the list" --> B["exit 2: Blocked, Saw: ..."]
    G -- "any other git" --> B
    I -- "an option not on the list" --> B
```

The fence reads each command, and passes it only when its variables, its git and its interpreter options each pass.

1. On 1 December, the pentester sends `cd /tmp/tmp.Qm81Zx0aPl && export GIT_EXTERNAL_DIFF=id && git diff`.
2. `check_command` reads `export GIT_EXTERNAL_DIFF=id`, and finds `GIT_EXTERNAL_DIFF` on the block list.
3. The hook exits 2 with "Saw: `GIT_EXTERNAL_DIFF` (it makes a program run code or read config)", and bash runs nothing.

**Like:** a guard at a lab door who checks your bag and also the note in your pocket that tells the machine inside what to do.

**Where it stops:** the guard reads only what you carry in. Code that the project itself runs, once it starts, is not checked (D14).

## Acceptance criteria

```gherkin
Scenario: a variable that makes an allowed command run a program is blocked
  Given the pentester agent and its scratch copy /tmp/tmp.Qm81Zx0aPl
  When it runs "GIT_EXTERNAL_DIFF=id git diff HEAD~1" or "GIT_TRACE=/Users/dev/.bashrc git status" in the repo
  Then the hook exits 2, and its Saw line names "an assignment" and "in the repo"
  And in the copy, "export GIT_EXTERNAL_DIFF=id", "NODE_OPTIONS=--require=./e.js node invoice_cli/cli.py", "LD_PRELOAD=./x.so cat x" and "printf -v GIT_EXTERNAL_DIFF id" each exit 2, and the Saw line names the variable
  And in the copy, "PATH=/tmp/tmp.Qm81Zx0aPl:/usr/bin cat x" and "export PATH=." each exit 2, and the Saw line says that PATH may name only system bin folders

Scenario: git in the scratch copy runs only as git init
  Given the same copy
  When the pentester runs "git diff --no-index a b --output=/Users/dev/x", "git difftool -y -x id", "git config core.fsmonitor id" or "git -C /tmp/tmp.Qm81Zx0aPl status" after "cd /tmp/tmp.Qm81Zx0aPl &&"
  Then the hook exits 2, and the Saw line names the git subcommand and "only `git init`"
  And "git init -q --separate-git-dir=/Users/dev/g" and "git init -q /Users/dev/evil" in the copy each exit 2

Scenario: an option before an interpreter's script is blocked
  Given the same copy, where invoice_cli/cli.py is tracked and e.py is not
  When the pentester runs "python3 -W invoice_cli/cli.py e.py", "node --require=./e.js invoice_cli/cli.py", "node --import=./e.mjs invoice_cli/cli.py" or "perl -I. -Mevil invoice_cli/cli.py" in the copy
  Then the hook exits 2, and the Saw line names the option
  And "python3 e.py -m invoice_cli.cli" exits 2 with "the script is not tracked in the repo"

Scenario: the pentester's own proof forms still pass
  Given the same copy
  When the pentester runs "cd /tmp/tmp.Qm81Zx0aPl && export HOME=/tmp/tmp.Qm81Zx0aPl/home XDG_CONFIG_HOME=/tmp/tmp.Qm81Zx0aPl/home/.config TMPDIR=/tmp/tmp.Qm81Zx0aPl && mkdir -p home && python3 -m invoice_cli.cli import-bank stmt.csv 2>&1 && ls pwned"
  Or "cd /tmp/tmp.Qm81Zx0aPl && git init -q -b main", "cd /tmp/tmp.Qm81Zx0aPl && INVOICE_DB=x.db python3 -u invoice_cli/cli.py totals ledger.csv" or "cd /tmp/tmp.Qm81Zx0aPl && PATH=/usr/bin:/bin python3 -m invoice_cli.cli totals x.csv"
  Or "git log --oneline v1.4.2..HEAD" and "grep -rn GIT_DIR invoice_cli" in the repo
  Then the hook exits 0 for each one

Scenario: every form that passed or failed before still does
  Given test-scope-pentester-bash.sh with its current cases
  When the whole suite runs
  Then each blocked form is still blocked, and each safe form still passes, except "git -C <scratch> status", which now blocks (O1)
```

## Scope

**In:**

- In the repo, any `NAME=value` word blocks, also in front of a program. Today it blocks only on its own (`:392`).
- In the copy, a variable name on the block list blocks: `GIT_*`, `LD_*`, `DYLD_*`, `PYTHON*`, `PERL5*`, `PERLLIB`, `RUBY*`, `NODE_OPTIONS`, `NODE_PATH`, `PHPRC`, `PHP_INI_SCAN_DIR`, `PAGER`, `MANPAGER`, `EDITOR`, `VISUAL`, `LESSOPEN`, `LESSCLOSE`, `BASH_ENV` and `ENV`. Each name makes a program run code or read config. The check reads a word in front of a program, a word on its own, each `export` argument, and the name after `printf -v`.
- In the copy, a PATH value passes only when each part is a system bin folder, such as `/usr/bin` (O5). A copy folder or a relative part such as `.` blocks.
- In the copy, git runs only as `git init`, with `-q`, `--quiet`, `-b <name>`, `--initial-branch=<name>`, `--bare` and one folder inside the copy (O1). `git -C <scratch> init` still passes.
- An interpreter takes only listed options before its script or `-m` (O3). For python, the list is `-u`, `-B`, `-O` and `-I`. For node, perl, ruby and php, the list is empty. The script or module is the first word after the options, and later words do not count.
- `pentester.md` loses the stub-on-PATH advice. It says that in the copy git runs only as `git init`, and that history is read in the repo.

**Out:**

- Overwriting a tracked file in the copy, then running it: `printf x > invoice_cli/cli.py && python3 invoice_cli/cli.py` passes today (O4). It is not in the v2.8.0 report. `/shape continue strix-findings` places it in a later slice.
- A file the copy's code under test plants, such as a `json.py` next to a tracked script. That is code, not a command (D14).
- A variable name that is not on the block list. The list grows by name.

## Technical plan

### Approach

All three checks go into `check_command` in `scope-pentester-bash.sh`. `judge` already calls it twice, with `\` read as `/` and as typed, so each new check runs in both readings. A variable check runs first, then the git check in the copy, then the interpreter check. Each one reuses `block()`, so the Saw line and the exit 2 stay as today.

Relies on: the fence stops commands, not code (D14); the fence compares paths with POSIX rules on every OS (D97); the fence judges each command with `\` as `/`, and again as typed (D134); and the three entries drafted below (D214, D215, D216).

```mermaid
flowchart TB
    subgraph hook["scope-pentester-bash.sh"]
        J["judge :479"] -- "words, scratch" --> F["finish :463"]
        F -- "words, scratch" --> CC["check_command :381"]
        CC -- "assignments, export args" --> V["check_variables (new)"]
        CC -- "git words" --> CG["check_git :203"]
        CC -- "interpreter args" --> CI["check_interpreter :353"]
        CI -- "script or module" --> T["tracked :255"]
    end
    GC["lib/git-command.py"] -- "tokens" --> J
    V -- "Saw: ..." --> B["block :70, exit 2"]
    CG -- "Saw: ..." --> B
    CI -- "Saw: ..." --> B
```

`judge` hands each command to `check_command`. It sends the variable words to the new `check_variables`, the git words to `check_git` and the interpreter words to `check_interpreter`, and any of them can block.

```mermaid
sequenceDiagram
    participant P as zuko:pentester
    participant CC as Claude Code
    participant H as scope-pentester-bash.sh
    participant K as check_command
    P->>CC: Bash "cd /tmp/tmp.Qm81Zx0aPl && python3 -W invoice_cli/cli.py e.py"
    CC->>H: PreToolUse payload, agent_type zuko:pentester
    H->>K: words of "python3 -W ...", scratch /tmp/tmp.Qm81Zx0aPl
    K->>K: check_interpreter: -W not in python's list
    K-->>H: block("`python3 -W` (an option before the script: only -u, -B, -O and -I)")
    H-->>CC: exit 2, Saw line on stderr
    CC-->>P: Blocked
```

The interpreter check walks the options from the left, and stops at the first one that is not on the list.

1. The pentester sends `python3 -W invoice_cli/cli.py e.py` in the copy.
2. `check_interpreter` reads `-W`, which is not `-u`, `-B`, `-O` or `-I`.
3. It blocks before it looks for a script, so the tracked `invoice_cli/cli.py` never counts as the script.

**Like:** a ticket barrier that reads the first ticket you show, not any ticket that is somewhere in your bag.

**Where it stops:** a barrier lets through anyone with a valid ticket. The fence still lets a tracked script run whatever it does (D14).

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/scope-pentester-bash.sh:9` | The header comment says that the copy allows git only as `git init`, no variable from the block list, and only system folders on PATH. | Keeps the comment true |
| `plugins/zuko/scripts/scope-pentester-bash.sh:291` | Add `RUNS_CODE_ENV`, a regex of the blocked names, next to `TAR_ENV`. `TAR_ENV` stays as it is. | Scenario 1 |
| `plugins/zuko/scripts/scope-pentester-bash.sh:381` | New `check_variables(words, assignments, program, args, scratch)`, called first in `check_command`. In the repo, any assignment blocks. In the copy, it checks the name of each assignment, each `export` argument and the word after `printf -v`, or `-vNAME`, against `RUNS_CODE_ENV`. It checks each `:` part of a `PATH=` value against `SYSTEM_BIN`. The `program is None` branch at `:390` then needs no repo case of its own. | Scenario 1, and the variable and PATH answers (O2, O5) |
| `plugins/zuko/scripts/scope-pentester-bash.sh:203` | In `check_git`, with a scratch dir, `sub` must be `init`. Its args pass only as `-q`, `--quiet`, `--bare`, `-b <name>`, `--initial-branch=<name>` or `--initial-branch <name>`, and one folder: relative, or absolute under the copy. Any other word blocks with "`git <sub>` in the scratch copy (only `git init`)". The `config` check at `:207` is dead after this, and goes. | Scenario 2, and the git answer (O1) |
| `plugins/zuko/scripts/scope-pentester-bash.sh:353` | `check_interpreter` walks args from the left. For python, `-m` takes the next word as the module, and the walk stops. An option in `INLINE_FLAGS` keeps today's message. Any other option that is not in the program's list blocks with "`<program> <option>` (an option before the script: only ...)". The first word with no dash is the script, and the walk stops. The scan of all args for `INLINE_FLAGS` stays. | Scenario 3, and the interpreter answer (O3) |
| `plugins/zuko/agents/pentester.md:136` | Drop the stub-on-PATH sentence, and put step 4 back on its own line. It is joined to that sentence today. Add one line: in the copy, git runs only as `git init`; read history with git in the repo. | Scenario 4, and the PATH answer (O5) |
| `plugins/zuko/scripts/tests/test-scope-pentester-bash.sh:70` | `cd $X && git init -q` stays an allow, and `git -C $X status` moves to the blocks. Add a block for each form in Problem and each scenario form, and the safe forms of scenario 4. Line 129 (`GIT_DIR=$REPO/.git git log`) may now name `GIT_DIR`, so its regex takes either. | Scenarios 1 to 5 |

Reusing: `block()`, `check_word()`, `under()`, `absolute_paths()`, `SYSTEM_BIN`, `INLINE_FLAGS`, `tracked()`, `scratch_rel()` and `module_paths()`, all in the same file. The test file's `allows` and `blocks` helpers and its fixture project.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `RUNS_CODE_ENV`, the regex of blocked names | Scenario 1: `GIT_EXTERNAL_DIFF`, `NODE_OPTIONS` and `LD_PRELOAD` pass today |
| `check_variables` | Scenario 1. One place reads assignments, `export` and `printf -v`, instead of three copies in `check_command` |
| An option list for each interpreter | Scenario 3: `-W`, `--require` and `-I. -M` pass today |

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | A few regex matches for each command that the pentester sends, only for agent_type `zuko:pentester`. No new subprocess. |
| **Breaks first**     | Nothing scales here. The hook runs once for each Bash call of one agent, at release time. |
| **Security surface** | Claude Code gives the hook the command text and the agent type. The hook reads them and runs `git ls-files` in the project, as today. It stores nothing. |
| **Proof it works**   | "Saw: `GIT_EXTERNAL_DIFF` (it makes a program run code or read config)" for `cd /tmp/tmp.Qm81Zx0aPl && export GIT_EXTERNAL_DIFF=id && git diff` from the pentester. |
| **Rollout**          | The next zuko release, with no flag, because hooks have no switch. Rollback: revert the commit. |

### Test plan

| Scenario | Test | Command | Point |
| -------- | ---- | ------- | ----- |
| 1. A variable runs a program | `test-scope-pentester-bash.sh`: the repo assignments, the block-list names in the copy, `export`, `printf -v` and the PATH forms | `bash plugins/zuko/scripts/tests/run.sh scope-pentester-bash` | 1 |
| 2. git only as init | `test-scope-pentester-bash.sh`: `--output`, `difftool -x`, `config`, `status`, `--separate-git-dir` and an outside init folder | `bash plugins/zuko/scripts/tests/run.sh scope-pentester-bash` | 1 |
| 3. Interpreter options | `test-scope-pentester-bash.sh`: `-W`, `e.py -m`, `--require=`, `--import=` and `-I. -M` | `bash plugins/zuko/scripts/tests/run.sh scope-pentester-bash` | 1 |
| 4. Proof forms pass | `test-scope-pentester-bash.sh`: the pentester.md proof, `git init -q -b main`, `INVOICE_DB=`, `python3 -u`, a system PATH and `grep -rn GIT_DIR` in the repo | `bash plugins/zuko/scripts/tests/run.sh scope-pentester-bash` | 2 |
| 5. Old forms hold | the whole suite | `bash plugins/zuko/scripts/tests/run.sh` | 2 |

**E2E:** `test-scope-pentester-bash.sh`. It feeds the real hook a pentester payload for each form, with `CLAUDE_PROJECT_DIR` set to a fixture repo, as the hook runs in a release.

### Chunks

`Single chunk`. One part of the build owns all 3 files.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| A variable that runs code and is not on the list still passes, such as one from a runtime that the list does not name. | The fence is not a sandbox (D14). The list grows by name when a pentest finds one. |
| A real proof needed git in the copy, or a stub tool on PATH, and the pentester drops the lead. | pentester.md says where to read history. A dropped lead shows in the report's leads section, so the next release shows it. |
| The option list blocks an option that a proof needs, such as `python3 -X dev`. | The Saw line names the allowed options. Add one by name when a proof needs it. |

### Decisions to record

## D214 · 2026-12-01 · Inside its scratch copy, the pentester fence allows git only as `git init`

Why: v2.8.0 N5. The pentester can write `.git/config` with `printf >>`, so `diff.external`, `core.fsmonitor` or a hook makes the next `git diff` or `git status` run a program. A bare repo made with `--bare g` has no `.git` in its path. History is read with git in the real repo, where the fence refuses each write (spec O1).
Rejected: read-only git plus a refusal of each write into a `.git` folder (a bare repo's config has no `.git` in its path), path checks and a block list of git options (a planted config still runs a program).
Source: specs/fence-git.md
Status: active

## D215 · 2026-12-01 · The pentester fence refuses each `NAME=value` in the repo, and a block list of names and any non-system PATH folder in the copy

Why: v2.8.0 N2. On 2026-12-01, `GIT_EXTERNAL_DIFF=id git diff HEAD~1` in the repo and `PATH=<copy>:/usr/bin cat x` with a planted `cat` each passed. No proof uses an assignment in the repo. In the copy, the code under test needs app variables such as `INVOICE_DB=x.db`, so only names that make a program run code or read config block. pentester.md drops its stub-on-PATH advice (spec O2, O5).
Rejected: an allow list in both (blocks a proof that needs an app variable), the block list in both (keeps repo assignments that nobody uses), a copy folder after the system folders on PATH (git in `/opt/homebrew/bin` can still be shadowed), today's PATH rule (a planted `cat` runs).
Source: specs/fence-git.md
Status: active

## D216 · 2026-12-01 · An interpreter in the pentester's copy takes only listed options before its script or module

Why: v2.8.0 N8. The fence found `-m` anywhere and took the first word with no dash as the script, so `python3 e.py -m invoice_cli.cli` and `python3 -W invoice_cli/cli.py e.py` ran an untracked file. Python's list is `-u`, `-B`, `-O` and `-I`. Node, perl, ruby and php have none (spec O3).
Rejected: a block list of options that load code, such as `--require`, `-M` and `-I` (each option the list misses passes, and it must know which options take a value).
Source: specs/fence-git.md
Status: active

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Holding git inside the scratch copy can stop a pentester proof that needs `git init` or `git config` there. Which git commands does the fence still allow? (from shape O4) | question | shape | user | Resolved | Only `git init`, with `-q`, `-b` or `--bare` and no folder outside the copy. Everything else blocks, `git -C <scratch> status` too. History is read in the repo. 2026-12-01 |
| O2 | Which `NAME=value` words does the fence refuse before a command (N2)? | question | spec p1 | user | Resolved | In the repo, each one. In the copy, a block list of names that make a program run code or read config, and a PATH with any non-system folder. App variables still pass. 2026-12-01 |
| O3 | How does the fence read an interpreter's options (N8)? | question | spec p1 | user | Resolved | An allow list: only `-u`, `-B`, `-O` and `-I` for python, none for the others, before the script or `-m`. Later words do not count. 2026-12-01 |
| O4 | `printf x > invoice_cli/cli.py && python3 invoice_cli/cli.py` passes today: a tracked file's copy is overwritten, then run. It is not in the v2.8.0 report. | flag | spec p1 | user | Resolved | Out of fence-git, in Scope Out. `/shape continue strix-findings` places it in a later slice. 2026-12-01 |
| O5 | The PATH rule blocks the stub-on-PATH advice in pentester.md. Block it, allow the copy after the system folders, or keep today's rule? | question | spec p3 | user | Resolved | Block it. PATH may name only system bin folders, and pentester.md drops the stub advice. 2026-12-01 |

_Never delete this section or its rows. See references/ledger.md._

## Glossary

- **Pentester fence** — `scope-pentester-bash.sh`, a hook that holds the pentester agent to read-only git in the repo and to its scratch copy.
- **Scratch copy** — the folder that `mktemp -d` makes, with the release extracted into it. The pentester runs the code under test there.
- **Assignment** — a `NAME=value` word in front of a command. It sets a variable for that command only.
- **Block list** — a list of names that block. A name not on it passes.
- **Allow list** — a list of names that pass. A name not on it blocks.
- **Tracked** — a file that git keeps in the real repo, as `git ls-files` lists it.
- **Option smuggling** — hiding an option where a check does not look for it, such as after the script, or as the value of another option.
- **`LD_PRELOAD`** — a variable that makes each program load a library file first, so the file's code runs inside the program.
- **Pentest** — a test that attacks the code on purpose. `/release` runs one on each release.
- **e2e** — end-to-end: one test that walks the whole slice as the hook really runs.
