# stdin-git

**Version:** v1 · **Status:** Shipped · **Type:** Bug · **Project type:** CLI/Library

**Shape doc:** docs/specs/strix-findings/shape.md
**Depends on:** None

The git and rm guards read a command that a shell gets on stdin, and read `$'...'` and `$"..."` words as bash does. Today `bash <<<'git push --force origin main'` and `git $'\x70ush' --force origin main` each pass every guard.

## Brief

_Updated 2026-11-30 by /ship stdin-git._

**Where we are**

- Shipped on this branch: every gate passes, and the PR waits for your yes to push and merge.
- Two reviews found 10 more bypasses, and each one is fixed with a test (O10, O12).
- The 6 Node tests that fail on `main` fail here too (O9).

**Your call:** none.

**Next:** `/spec target-host`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

zuko's guards stop every command that the v2.8.0 pentest showed slips past them.

Done when:

1. **Each bypass blocked.** Each command in the v2.8.0 report's Findings and Needs validation, except N1, has a test that runs the real hook and gets a block. _This slice completes it._
2. **Safe commands still pass.** The release step's own commands and the whole suite pass on each slice's branch. _This slice completes it._
3. **Next pentest clean.** The v2.9.0 report and its Strix run list none of these commands again.

## Problem

The parser in `git-command.py` drops each heredoc body as text (`strip_heredocs`, `:316`), and reads a here-string as a plain word. It reads a shell's script only from `-c` (`shell_strings`, `:630`). shlex reads `$'\x70ush'` as `$\x70ush`, so the escape is never decoded. On 2026-11-30, each command below exited 0 from the real `block-dangerous.sh`, in a repo on `main` (report rows N7 and N4):

| Command | What bash does |
| ------- | -------------- |
| `bash <<'EOF'` / `git push --force origin main` / `EOF` | force-pushes main |
| `bash <<<'git push --force origin main'` | force-pushes main |
| `echo 'git push --force origin main' \| bash` | force-pushes main |
| `cat <<EOF \| bash` / `git push -f origin main` / `EOF` | force-pushes main |
| `bash <<<'rm -rf ~'` | deletes the home folder |
| `git $'\x70ush' --force origin main` | force-pushes main |
| `git push $'--force' origin main` | force-pushes main |
| `git $"push" --force origin main` | force-pushes main |
| `rm -rf $'/'`, `rm -rf $'\x2f'` | deletes `/` |

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | Yes. The shared parser, and the hook that blocks on what it prints. |
| One e2e test walks it         | Yes. `test-block-dangerous.sh` feeds the real hook a payload for each form. |
| Worth shipping alone          | Yes. It closes a force push, a commit on `main` and a home-folder delete in every session. |
| Fits (≤5 scenarios, ≤2 areas) | Yes. 5 scenarios, one area: the shared parser. |

**Path:** light. A bug fix in 3 files, with no new interface, data or dependency. Pause 2 is skipped, and pauses 1 and 3 are one stop.

## Flow

```mermaid
flowchart LR
    C["Claude"] -- "bash <<<'git push -f origin main'" --> H["block-dangerous.sh"]
    H -- "command text" --> P["git-command.py tokenise"]
    P -- "here-string, heredoc body, $'...' decoded" --> N["one more line: push -f origin main"]
    N -- "push_re, commit_re, --rm" --> B["exit 2: Blocked"]
    P -- "pipe or <( ) into a shell: exit 3" --> B
    P -- "nothing found" --> A["exit 0: bash runs it"]
```

The parser adds the text that a shell reads on stdin as one more command line, and the hook judges that line as it judges any other. A shell that reads another program's output is a command the parser cannot check.

## Acceptance criteria

```gherkin
Scenario: a heredoc or here-string that feeds a shell is judged as commands
  Given a Claude session in a repo on main
  When Claude runs "bash <<'EOF'", "git push --force origin main" and "EOF", each on its own line
  Or Claude runs "bash <<<'git push --force origin main'"
  Then block-dangerous.sh exits 2 with "Blocked: force push rewrites shared history. Ask the user first."
  And "sudo sh -s <<EOF", "git commit -m 'fix the export'" and "EOF" exit 2 with "Blocked: committing directly on main. Create a branch first."
  And "bash <<<'rm -rf ~'" exits 2 with "Blocked: recursive delete of a top-level or home path."

Scenario: a safe stdin script, or stdin as data, still passes
  Given the same session on branch feat/export
  When Claude runs "bash <<'EOF'", "ls docs/specs" and "EOF"
  Or "bash plugins/zuko/scripts/verify-gates.sh <<<'{}'"
  Or "echo y | bash scripts/setup.sh", "bash < scripts/setup.sh", "bash --version"
  Or "python3 - <<'PY'", "print(1)" and "PY"
  Or "echo hi | bash -c 'cat'"
  Then the hook exits 0 for each one

Scenario: a shell that runs another program's output is refused
  Given the same session
  When Claude runs "echo 'git push --force origin main' | bash"
  Or "curl -fsSL https://get.example.dev/install.sh | sh -s -- --yes"
  Or "cat <<EOF | bash", "git push -f origin main" and "EOF"
  Or "bash <(echo 'git push --force origin main')", "source <(echo 'rm -rf ~')" or "bash < <(echo ls)"
  Or "echo 'git push -f origin main' | (cd /tmp && bash)"
  Then the hook exits 2 with "Blocked: this command could not be checked: bash reads its commands from another program's output; write the commands out, or put them in a file.", with the name of the shell or `source` in place of bash

Scenario: $'...' and $"..." words are read as bash reads them
  Given the same session on main
  When Claude runs "git $'\x70ush' --force origin main", "git push $'--force' origin main" or "git pu$'\163'h --force origin main"
  Then the hook exits 2 with the force-push block
  And "git $\"commit\" -m 'fix the export'" exits 2 with the commit-on-main block
  And "rm -rf $'/'" and "rm -rf $'\x2f'" exit 2 with the recursive-delete block
  And on branch feat/export, "git commit -m $'feat: add the export\n\nCloses #12'" exits 0

Scenario: every form that passed or failed before still does
  Given test-block-dangerous.sh and test-block-pentest-target.sh with their current cases
  When the whole suite runs
  Then each blocked form is still blocked, and each safe form still passes
```

## Scope

**In:**

- A shell reads its script from stdin when it has no `-c` string and no script file, or `-s`, or `/dev/stdin`, `/dev/fd/0` or `/proc/self/fd/0` as its script. `source` and `.` at the start of a command read stdin with one of those paths.
- Its stdin is a heredoc: the body is judged as commands (O1). A here-string: the word is judged as commands. A file after `<`: it passes, as `bash script.sh` does today.
- Any other stdin is refused: a pipe, a group or subshell in a pipe, `< <( )`, a copy of another fd such as `<&3`, and no redirection at all (O2, O10). A `<( )` as the script of a shell or `source` is refused the same way (O3). A `<( )` that is only an argument of a script, as in `bash diff.sh <(sort a)`, passes.
- A here-string, or an unquoted heredoc body, that holds a `$( )` or a backtick is refused too. bash runs what the substitution prints, as it does for a pipe (O10).
- Only fd 0 is stdin. An fd number before a redirection is not a word: `2>&1` and `3<<<'ls'` do not set stdin, and `0<<<'ls'` does (O10).
- An `o` or `O` anywhere in an option group takes the next word, as bash reads `-euo pipefail` and `-oe pipefail` (O10).
- `bash --version` and `bash --help` run no script, and pass.
- `$'...'` is read with bash's escapes: `\n`, `\t`, `\\`, `\'`, `\nnn` octal, `\xHH`, `\uHHHH`, `\UHHHHHHHH`, `\cX` and the rest. A `\0` ends the word, as bash ends it. `$"..."` is read as `"..."`.
- Each guard that calls `tokenise` gets these reads: the git, rm, secret, attribution, release-commit and verifier guards, the pentester fence and the pentest one-host guard.

**Out:**

- A script file: `bash script.sh` and `bash < script.sh` keep passing. The guard's own block message tells Claude to put a command it cannot read in a file.
- An interpreter that is not a shell, such as `python3 - <<EOF` with `os.system("git push -f")`. The shape scoped this slice to shells, and `python3 -c` passes today too.
- A variable in the text of a here-string or heredoc, such as `bash <<<"$CMD"`. It stays unread, as `eval "$CMD"` does today (O5).
- The `python3 -` form in the pentest one-host guard (shape O5). That is target-host.
- `GIT_*` program variables and git inside the pentester's scratch copy. That is fence-git.

## Technical plan

### Approach

Three reads go into the parse that every guard shares. `tokenise` (`git-command.py:819`) rewrites each `$'...'` and `$"..."` to a plain quoted word before shlex reads it. `strip_heredocs` (`:316`) keeps each body it drops under a mark. A new `stdin_scripts(tokens)` finds each shell that reads stdin, and gives back its heredoc body or here-string as one more nested command, or refuses the command.

1. Claude runs `bash <<<'git push --force origin main'` in a repo on `main`.
2. `block-dangerous.sh:32` gives the text to `git-command.py`, and `tokenise` reads the tokens `bash`, `<<<` and `git push --force origin main`.
3. `stdin_scripts` finds `bash`, sees that `reads_stdin([])` is true, and takes the word after `<<<`.
4. `tokenise` parses that word one level deeper and adds its words after a newline token, as it does for a `bash -c` string (D138).
5. The hook prints `push --force origin main`, `push_re` matches, and the hook exits 2.

**Like:** a mail room that opens a parcel addressed to the shredder and reads each page, but sends back a parcel that says "contents arrive later by phone".

**Where it stops:** the mail room sees the pages. The guard sees only the text before bash runs, so a variable in the body stays unread.

```mermaid
flowchart TB
    BD["block-dangerous.sh:32"] -- "command text on stdin" --> M["git-command.py main"]
    M -- "text" --> SH["strip_heredocs: body kept under a mark"]
    SH -- "text with marks" --> T["tokenise"]
    T -- "text" --> Q["bash_quotes: $'...' decoded"]
    Q -- "tokens" --> S["stdin_scripts"]
    S -- "body or here-string" --> T
    S -- "pipe or <( ): ValueError" --> M
    T -- "tokens with nested lines" --> M
    M -- "one git call per line, or exit 3" --> BD
```

`main` hands the text to `strip_heredocs` and `tokenise`. `stdin_scripts` sends each script it can read back into `tokenise`, and raises for one it cannot.

```mermaid
sequenceDiagram
    participant H as block-dangerous.sh
    participant T as tokenise
    participant S as stdin_scripts
    participant R as reads_stdin
    H->>T: "bash <<<'git push --force origin main'"
    T->>S: bash, <<<, git push --force origin main
    S->>R: [] (redirections dropped)
    R-->>S: True
    S-->>T: "git push --force origin main"
    T->>T: tokenise(text, depth + 1)
    T-->>H: push --force origin main
    H->>H: push_re matches, exit 2
```

Relies on: block-dangerous blocks a command the parser cannot read (D52); the parser reads nested commands to a depth of 3 (D138); the pentest guard judges each tool word, not only the program word (D192); a heredoc or here-string is judged and other stdin is refused (D207); each shell word is judged (D208); and `$'...'` is read as bash reads it (D209).

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/lib/git-command.py:205` | `openers_in`: each delimiter also carries where its word starts and ends in the line. | Scenario 1 |
| `plugins/zuko/scripts/lib/git-command.py:316` | `strip_heredocs`: swap each delimiter word on the opener line for a mark, and keep the body in a module table under that mark. The body still leaves the text, so the 64 KB count is the same. | Scenario 1 |
| `plugins/zuko/scripts/lib/git-command.py:630` | New `stdin_scripts(tokens)`, next to `shell_strings`. For each word whose last path part is in `SHELLS`, and for `source` or `.` at a command start, it takes the stdin of that command: a mark's body, a here-string's word, a file, or a refusal. | Scenarios 1, 2, 3 |
| `plugins/zuko/scripts/lib/git-command.py` | `reads_stdin` and `STDIN_PATHS`, moved in from `block-pentest-target.sh:133` and `:289` unchanged. `--version` and `--help` are checked in `stdin_scripts`, so the target guard keeps its own behaviour. | Scenarios 1, 3 |
| `plugins/zuko/scripts/lib/git-command.py` | Added by the two reviews: `stdin_shell` gives the shell and the fd it reads; `script_fd`, `script_word` and `path_fd` read a script path in any spelling, and `path_fd` takes the place of `STDIN_PATHS`; `stdin_scripts` keeps what each fd holds, with a numbered or named fd before a redirection; `prints_and_exits` and `takes_shell_value` read `--version` and an `o` group as bash does; `$$` is skipped before a quote in the three quote scanners (O10, O12, O13). | Scenarios 1, 3, 4 |
| `plugins/zuko/scripts/lib/git-command.py:567` | New `ansi_c_value(body)` next to `ansi_quoted_end`, and new `bash_quotes(command)`: outside quotes, each `$'...'` becomes `'value'`, with `'` written as `'\''`, and each `$"` becomes `"`. | Scenario 4 |
| `plugins/zuko/scripts/lib/git-command.py:819` | `tokenise`: run `bash_quotes` after `CONTINUATION`, before shlex. Add `stdin_scripts(tokens)` to `nested`, so `MAX_NESTING` caps it too. | Scenarios 1, 4 |
| `plugins/zuko/scripts/lib/git-command.py:1` | The module docstring names the stdin reads and the quote reads. | — |
| `plugins/zuko/scripts/block-pentest-target.sh:117` | Take `reads_stdin` and `path_fd` from `git_command`, as it takes `shell_string` now, and delete its own copies. | Scenario 5 |
| `plugins/zuko/scripts/tests/test-block-dangerous.sh` | One group for each of scenarios 1 to 4, with `run_hook` in the repo on `main`, and on `feat/export` for the passing forms. | Scenarios 1 to 5 |

Reusing: `shell_string` (to skip a `-c` shell), `is_separator`, `is_redirection`, `ansi_quoted_end`, the nested parse in `tokenise`, `reads_stdin` from the pentest guard, the hook's existing cannot-check block, and `run_hook` in the test file.

`block-dangerous.sh:35` prints only the part of the parser's reason after its last `": "`. So the reason has no `": "` in it.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| `stdin_scripts` | Scenarios 1 and 3: the stdin forms pass today. |
| The body table and marks in `strip_heredocs` | Scenario 1: the body of `bash <<EOF` is gone before `tokenise` sees the `bash`. |
| `bash_quotes`, `ansi_c_value` | Scenario 4: shlex keeps `$'\x70ush'` as `$\x70ush`. |

No new file, option or dependency. The move of `reads_stdin` makes one copy where there were going to be two.

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | One more walk over the tokens, and one quote walk over the text, in a hook that already runs on each Bash call. A heredoc to a shell gets one more parse, inside the depth cap of 3. |
| **Breaks first**     | A long heredoc body to a shell: the nested parse refuses a body over 64 KB (D51), and the hook blocks it. No logged call feeds a shell a heredoc today. |
| **Security surface** | Claude Code gives the hook the command text. The parser reads it, runs nothing and stores nothing. |
| **Proof it works**   | "Blocked: force push rewrites shared history." for `bash <<<'git push --force origin main'` in a real session. |
| **Rollout**          | The next zuko release, with no flag: hooks have no switch. Rollback: revert the commits. |

### Test plan

| Scenario | Test | Command |
| -------- | ---- | ------- |
| 1. Heredoc and here-string judged | `test-block-dangerous.sh`: the force push, the `sudo sh -s` commit and the `rm -rf ~` forms on `main` | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` |
| 2. Safe forms pass | `test-block-dangerous.sh`: the seven safe forms on `feat/export` | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` |
| 3. Other program's output refused | `test-block-dangerous.sh`: the six forms, with the cannot-check message | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` |
| 4. `$'...'` and `$"..."` | `test-block-dangerous.sh`: the four blocks on `main`, and the commit message on `feat/export` | `bash plugins/zuko/scripts/tests/run.sh block-dangerous` |
| 5. Old forms hold | the whole suite, `test-block-pentest-target.sh` among it | `bash plugins/zuko/scripts/tests/run.sh` |

**E2E:** `test-block-dangerous.sh`. It feeds the real `block-dangerous.sh` a PreToolUse payload for each form, and reads the exit code and the message.

### Chunks

`Single chunk`. The code is in `git-command.py`, with a two-line import change in `block-pentest-target.sh`, and the tests are in `test-block-dangerous.sh`.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| A shell name as an argument is blocked, such as `file ./bash` or `ps aux \| grep bash`. If each shell word is judged (O4), 10 of 36,268 logged Bash calls hit this. | The message names the shell. Quotes do not help, because `grep 'bash'` is blocked too. Claude can write a pattern that is not the name, such as `ps aux \| grep '[b]ash'`. The `$0` form `bash -c '...' bash` is blocked the same way (O11). |
| The mark in place of a delimiter shows in a printed git line, such as `commit -F - << <mark>`. | No caller reads the word after `<<`. The suite's printed-line tests run on the branch. |
| A decoded `$'...'` changes a printed line that a guard matched before, such as a commit message with `\n`. | Scenario 4 keeps a branch commit with `$'...\n...'` passing, and scenario 5 runs every old case. |

### Decisions to record

Recorded as D207, D208, D209.

## Review

2026-11-30 · 6 raw findings, 6 survived, 6 fixed.

- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:707` · read a quote after `$$` as a plain quote in `bash_quotes`, and in the two older scanners · `09f106e`
- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:788` · read the fd that a script path names in any spelling, such as `/dev//stdin` or `/dev/fd/3` · `08b4241`
- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:831` · read the fd that the path after `source` names · `08b4241`
- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:879` · a `<` from an fd path copies that fd, as `<&3` does · `08b4241`
- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:825` · skip the stdin check only for a leading `--version` or `--help` · `ee32b09`
- A01 Broken Access Control · `plugins/zuko/scripts/lib/git-command.py:851` · read a named fd before a redirection as its fd, not the script · `cd3ded3`

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Blocking every shell that reads stdin can block a heredoc that Claude uses for a safe script. Block each one, or read the body and judge the commands in it? (from shape O3) | question | shape | user | Resolved | Read the body, and judge it as a top-level command. 2026-11-30 |
| O2 | A pipe into a shell, such as `echo '...' \| bash` or `curl ... \| sh`: the script is another program's output. What happens? | question | spec p1 | user | Resolved | Block it as a command the guard cannot check. A script file, `bash script.sh` or `bash < script.sh`, keeps passing. 2026-11-30 |
| O3 | `bash <(echo ...)`, `source <(...)` and `bash /dev/stdin` are the same hole, and the report did not list them. Close them in this slice? | question | spec p1 | user | Resolved | Yes, with the pipe rule. 2026-11-30 |
| O4 | Which shell words does the stdin rule judge? Each word whose name is a shell, as the pentest guard does for curl (D192), blocks 10 of 36,268 logged calls, such as `file ./bash`. The program word past a wrapper list blocks fewer, but `stdbuf -o0 bash` passes. | question | spec p3 | user | Resolved | Each shell word, as the pentest guard judges each curl word (D192). The 10 false blocks cost less than a pass for each missing wrapper. 2026-11-30 |
| O5 | bash fills in `$VAR` and `\` escapes in an unquoted heredoc body before the shell reads it. The guard reads the body as written, so `git push $F origin main` there passes, as it does at the top level today. | flag | spec p3 | user | Accepted risk | The top-level rule has the same gap today, so the body form gives an attacker nothing new. A later slice can read `$VAR` for every form at once. 2026-11-30 |
| O6 | The plan drafted its three decision entries with the next three numbers. Open PR #165 (smell-list) already takes those numbers (D203 to D205). | flag | build | user | Decided alone | Chose: record the three entries with the three numbers after it (D207 to D209). Other: keep the first numbers, and renumber at merge. Undo: renumber the three entries and the Relies on line. 2026-11-30 |
| O7 | Scenario 3 said the block reads "a shell reads its commands from another program's output". The fence tests check that its block names the program it saw, such as `bash` or `zsh`, and the general words failed 4 of them. | flag | build | user | Decided alone | Chose: the reason names the shell or `source`, such as "bash reads its commands". Other: keep "a shell", and change the four fence tests. Undo: drop `% name` from the three `UNREADABLE_SCRIPT` uses in `git-command.py`. 2026-11-30 |
| O8 | The plan did not name `test-scope-pentester-bash.sh` or `test-block-pentest-target.sh`. The parser now refuses `printf x \| xargs sh`, `tar --to-command sh` and `echo curl ... \| sh` before the fence's own check and the target guard's host check see them. Each is still blocked. | flag | build | user | Decided alone | Chose: the two fence tests use `id` in place of `sh`, so they still test the xargs and tar checks, and the target test moves to the cannot-check group. Other: leave the tests on `sh`, and let them test the parser's refusal. Undo: `git revert 8c7b86e` for the test lines. 2026-11-30 |
| O9 | The whole suite gives 6 failures: `test-e2e-chrome-lookup.sh` (3), `test-e2e-node-lookup.sh` (2) and `test-e2e-rendered-drift.sh` (1). Each says "node: command not found". | flag | build | user | Decided alone | Chose: leave them. Node is not installed on this machine, and `origin/main` at `087833f` fails the same 6 in the same way. Other: install Node and run them again. Undo: none needed. 2026-11-30 |
| O10 | The code review proved 4 bypasses: `bash -euo pipefail <<<'...'` and `bash 2>/dev/null <<<'...'` pass, a pipe into `bash -s 3<<<'ls'` passes, and `bash <<<"$(curl ...)"` passes. It also found a false block on `bash diff.sh <(sort a)`, a traceback on `$'\uD800'`, and a wrong mitigation in Risks. Fix them in this slice? | question | review | user | Resolved | Yes, test-first. An o group takes a value, only fd 0 is stdin, `<&N` and a substitution in a here-string or unquoted heredoc are refused, `<( )` counts only as the script, a lone surrogate reads as U+FFFD, and the Risks line is corrected. 2026-11-30 |
| O11 | The review also found that `ash`, `mksh`, `yash` and other shells are not in `SHELLS`, which is older than this slice, and that the cannot-check block ends with advice about a broken quote. | flag | review | user | Accepted risk | Left for a later slice, at the user's word. `ash <<<'git push --force origin main'` still passes, as it did before this slice. 2026-11-30 |
| O12 | The review shape for a diff of 10 files asks for three verifier agents for each finding. Each of the 6 findings turns on what bash runs, and a verifier cannot run code. | flag | review | user | Decided alone | Chose: run each finding myself through this branch's hook, the hook on `087833f` and real bash with `echo RAN-INNER`, and keep each one that bash ran and the hook passed. All 6 held. Other: 18 verifier agents. Undo: run `/review stdin-git` again with the verifiers. 2026-11-30 |
| O13 | The first finding's misread of `$$'` is also in `quoted_substitutions` and `substitution_end`, which are older than this slice. On `087833f`, `echo $$'\' ; echo "$(git push --force origin main)" ; echo '\'` passes the guard. | flag | review | user | Decided alone | Chose: fix all three scanners in the same commit, with a test. Other: fix only `bash_quotes`, and leave the older form for a later slice. Undo: drop the two `$$` branches in those functions in `09f106e`. 2026-11-30 |
| O14 | Open PR #166 (envy-proof) merged while this PR's CI ran, and took the number D206. | flag | ship | user | Decided alone | Chose: keep main's entry, and renumber this slice's three entries and each citation of them to D207, D208 and D209. Other: none, because two entries cannot share a number. Undo: none needed. 2026-11-30 |

## Glossary

- **e2e** — an end-to-end test: it runs the real hook on a real command, not one function alone.
- **Pentest** — a test that attacks the code on purpose. `/release` runs one on each release.
- **stdin** — the input stream of a program. A shell with no script reads its commands from it.
- **Heredoc** — `<<EOF` lines `EOF`: text that bash gives a command on stdin.
- **Here-string** — `<<<'text'`: one string that bash gives a command on stdin.
- **Process substitution** — `<(cmd)`: bash runs `cmd` and gives its output as a file name.
- **ANSI-C quoting** — `$'...'`: bash reads escapes such as `\x63` inside it, so `$'\x63ommit'` is `commit`.
- **Locale quoting** — `$"..."`: a double-quoted string that bash can translate. With no translation file, it is the same as `"..."`.
- **shlex** — Python's standard module that splits a command into words, as a shell does.
