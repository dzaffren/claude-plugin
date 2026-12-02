# Strix findings

**Project type:** CLI/Library · **Status:** Shaped

## Brief

_Updated 2026-11-30 by /shape strix-findings._

**Where we are**

- Shaped: 6 slices close the 14 gaps from the v2.8.0 pentest report, and each slice owns one guard.
- PR #151 (target-wrappers, from guard-leads) ships first. It already closes Strix S1 and most of S4.

**Your call**

- Which slice to spec first. `rm-home-forms` is recommended, because its gap can delete a home folder outside any pentest.

**Next:** ship PR #151, then `/spec rm-home-forms`.

## Goal

**Locked:** 2026-11-30, by the user after the read-back.

zuko's guards stop every command that the v2.8.0 pentest showed slips past them.

Done when:

1. **Each bypass blocked.** Each command in the v2.8.0 report's Findings and Needs validation, except N1, has a test that runs the real hook and gets a block.
   Met 2026-12-03 by decided-rows: each report row except N1 has a test in its slice, and test-pr-body.sh and test-e2e-decision-pr.sh make the real gate fail an unreadable row (N6).
2. **Safe commands still pass.** The release step's own commands and the whole suite pass on each slice's branch.
   Met 2026-12-03 by decided-rows: the suite gives 5436 passed, and the 6 failing Node tests fail the same way on main; CI on #169 and #170 passed on Ubuntu and Windows.
3. **Next pentest clean.** The v2.9.0 report and its Strix run list none of these commands again.
   Owed by pentest-recheck. Not met at decided-rows on 2026-12-03: no v2.9.0 pentest report exists yet.

## Problem

The v2.8.0 release pentest found 14 commands that pass a zuko guard which should stop them: 7 confirmed, and 7 that Strix found and v2.7.0 already had. They can delete a home folder, reach a host outside a live pentest, commit on `main`, run a program past the pentester fence, commit a key, or drop a choice from the PR body.

## Today

```mermaid
flowchart LR
    C["Claude, or text that steers it"] -- "Bash command" --> H["PreToolUse hooks"]
    H -- "reads the command" --> P["git-command.py parser"]
    P -- "parsed calls" --> G["rm, git, target, fence and secret guards"]
    G -- "exit 0: missed form" --> B["bash runs it"]
    B -- "deletes, pushes, commits, connects" --> X["home folder, main, other host, a key in git"]
```

Each guard reads the command, and passes a form it does not know.

1. On 30 November, Strix sends `rm -rf ${HOME:?}` to `block-dangerous.sh`.
2. `protected_path` in `git-command.py:1091` knows only `$HOME` and `${HOME}`, so it says the path is safe.
3. The hook exits 0, and bash expands the word to the home folder.
4. rm deletes it. The same holds for `curl "http://127.0.0.2:8082#@127.0.0.1/"`, which the target guard reads as 127.0.0.1 and curl sends to 127.0.0.2.

**Like:** a door guard with a list of banned names, who lets in a banned man when he writes his name another way.

**Where it stops:** a guard at a door can ask a second question. A hook sees only the text once, before bash expands it, so each spelling must be on the list.

## Slices

```mermaid
flowchart LR
    W["PR #151 target-wrappers"] -- "net words read" --> T["3 target-host"]
    R["1 rm-home-forms"]
    S["2 stdin-git"] -- "parser reads stdin and $'...'" --> F["4 fence-git"]
    K["5 secret-shapes"]
    D["6 decided-rows"]
```

| # | Slice | Completes | What ships | Why this order |
|---|-------|-----------|------------|----------------|
| 1 | rm-home-forms | 1, 2 | The rm guard blocks `${HOME:-x}`, `${HOME:?}`, `${HOME%/}`, a brace such as `{/,}` or `$HOME/{.,}*`, and a glob in a middle part such as `/h*/someuser` (S5, P1, P2). | Its gap deletes a home folder in any session, not only in a live pentest. One function, `protected_path`. |
| 2 | stdin-git | 1, 2 | The git and rm guards read a command that bash gets on stdin, through a heredoc, a here-string or a pipe into a shell, and read `$'...'` and `$"..."` words as bash does (N7, N4). | A force push or a commit on `main` passes today in any session. The parser change helps the fence too. |
| 3 | target-host | 1, 2 | During a live pentest, the one-host guard reads the host that curl connects to: it drops a `#` fragment first, and blocks a second bare host, `-L`, a proxy variable and a curl config file. It also judges `python3 -` and the tools #151 does not cover (S2, S3, S4). | Builds on #151's reading of each net tool word. Its gap needs a live pentest, which is rarer than a normal session. |
| 4 | fence-git | 1, 2 | The pentester fence blocks a `GIT_*` program variable before an allowed command, holds git inside the scratch copy, and reads `python3 e.py -m`, `-W` and `node --require=` (N2, N5, N8). | The fence holds only the pentester agent, at release time. It reuses slice 2's parser reads. |
| 5 | secret-shapes | 1, 2 | The secret scan also finds an unquoted `key=value` secret, Stripe `sk_live_` keys, GitHub `gho_` tokens, AWS `ASIA` keys and a password in a connection URL (N3). | A new pattern list, with no code shared with the slices above. |
| 6 | decided-rows | 1, 2 | The ship gate fails a choice made without you (a Decided alone row) that it cannot read: a row with an unescaped pipe, or a Status cell in another case (N6). | Not a security gap: a dropped row hides a choice from the PR body. Last, because no command reaches a file or a host. |

## Not doing

- **N1, the slow inline-code regex.** `owasp.md` never counts a regex DoS, and the only input is the user's own spec. The user chose to leave it out.
- **The 5 OUTSIDE findings.** They are in files that the release range did not name, mostly the vendored design-taste scripts. The user chose to leave them out.
- **The 4 pentester findings that the verifiers rejected as older than v2.7.0:** `git add x && git commit` past the secret scan, `export GIT_DIR=...` past the commit guard, `git send-pack --force`, and a `trailer.<token>.key` alias. They are not Strix findings, and the user scoped this idea to the Strix rows.
- **The dropped lead on the hook's `if` filter.** Its verifier read v2.7.0 wrong, and the gap is older than this range.

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | PR #151 already closes S1 and most of S4. Ship it first, or fold it into a new slice? | question | shape | user | Resolved | Ship it first: rebase it onto `main`, run its gates, and merge it, with a yes before the push and the merge. 2026-11-30 |
| O2 | Which findings does the idea close? | question | shape | user | Resolved | The 5 confirmed, the pentester's 2 rm findings, and the 8 Needs validation rows except N1. 2026-11-30 |
| O3 | Blocking every shell that reads stdin can block a heredoc that Claude uses for a safe script. Block each one, or read the body and judge the commands in it? | question | shape | user | Handed to stdin-git | |
| O4 | Holding git inside the scratch copy can stop a pentester proof that needs `git init` or `git config` there. Which git commands does the fence still allow? | question | shape | user | Handed to fence-git | |
| O5 | Does #151 judge `python3 -` with a script on stdin, or only a shell on stdin? The S4 verifier confirmed the `python3 -` form on `main`. | assumption | shape | Claude | Handed to target-host | |

## Glossary

- **Pentest** — a test that attacks the code on purpose. `/release` runs one on each release.
- **Strix** — a second attacker that `/release` runs on a copy of the release, with the user's own LLM key.
- **Pentest one-host guard** — `block-pentest-target.sh`. During a live pentest, it blocks each request to a host that is not the one target.
- **Pentester fence** — `scope-pentester-bash.sh`. It holds the pentester agent to read-only git and its scratch copy.
- **Heredoc** — `<<EOF` lines `EOF`: text that bash gives a command on stdin.
- **Here-string** — `<<<'text'`: one string that bash gives a command on stdin.
- **ANSI-C quoting** — `$'...'`: bash reads escapes such as `\x63` inside it, so `$'\x63ommit'` is `commit`.
- **Needs validation** — a report row whose verifier could not confirm it. It never blocks a release.
