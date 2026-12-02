# Lessons

One line per lesson. Loaded into every session in this repo.

- A gate that scanned nothing must never exit 0 — report scope on every
  outcome, error on an absent target, and test the empty case.
  ([detail](gate-scanned-nothing-is-not-a-pass.md))
- A skill edited this session does not take effect this session — start a new
  session, or execute the new instructions by hand.
  ([detail](skills-load-at-session-start.md))
- Check that a worktree agent actually committed — the denial is not uniform,
  and a silent one loses the chunk.
  ([detail](worktree-agents-cannot-commit.md))
- Reverse a patch with `git apply -R`, never with checkout — checkout discards
  the user's uncommitted work too.
  ([detail](never-checkout-to-undo-a-patch.md))
- Pick `${CLAUDE_PLUGIN_ROOT}` or `${CLAUDE_SKILL_DIR}` by where the file lives,
  not by the surrounding style.
  ([detail](plugin-root-vs-skill-dir.md))
- In a numbered skill, the producing step must be numbered below the one that
  reads it — otherwise it skips silently.
  ([detail](producer-steps-run-before-consumers.md))
- When parallel chunks would share a file, re-cut them by file — disjoint
  ownership is what keeps the merges clean.
  ([detail](chunk-by-file-not-by-story.md))
- A guard whose verdict depends on the current branch or staged diff must be
  tested against a scratch repo in that state, not the session's.
  ([detail](test-the-guard-where-it-fires.md))
- Swapping a broad matcher for a precise one turns false blocks into false
  allows — diff old against new on the same inputs before shipping.
  ([detail](tightening-a-matcher-trades-blocks-for-allows.md))
- A finding-verifier has no Bash — when a finding turns on real library
  behaviour, run it yourself instead of trusting the vote.
  ([detail](verifiers-cannot-run-code.md))
- The test harness is the first chunk, never the last — a fixture written
  after the code it covers never failed for the right reason.
  ([detail](harness-before-the-chunks-it-proves.md))
- A guard or a stage step that acts like an older version of itself is the
  installed plugin cache, not the repo — diff the two before trusting it.
  ([detail](installed-plugin-lags-the-repo.md))
- Write a guard's pattern from the artifact it must catch, pasted verbatim —
  not from the spec's prose description of it.
  ([detail](match-the-artifact-not-its-description.md))
- When the exception set is closed, name it in a list — a parser that infers
  which braces are real trades false positives for silent false negatives.
  ([detail](a-list-you-can-read-beats-a-parser-that-infers.md))
- `rebase -i` does not work here — reword a commit by replaying the branch onto
  its base with cherry-pick, and diff against a backup to prove only the
  message moved.
  ([detail](reword-a-commit-without-rebase-i.md))
- Run the whole suite before building on it — a red baseline is its own
  light-path fix first, and exit 127 in a test means a missing command.
  ([detail](run-the-suite-before-you-build.md))
- A worktree agent starts from `main`, not your feature branch — a dependent
  chunk's prompt names the commit it needs and tells it to fast-forward first.
  ([detail](worktree-agents-start-from-main.md))
- A gate's passing branch matches the one allowed value; the catch-all fails
  and names what it saw — denylisting bad values fails open.
  ([detail](gates-allow-the-pass-not-block-the-fail.md))
- A new gate check breaks every fixture that lacks what it checks — commit
  the fixture update before the gate so each commit stays green.
  ([detail](a-new-gate-check-breaks-every-fixture.md))
- A run-once step that gains an artifact a gate requires needs a backfill path
  in a recurring stage, or repos onboarded earlier can never pass.
  ([detail](run-once-steps-need-a-backfill-path.md))
- Integrate a chunk's worktree branch by cherry-pick — a merge commit's
  subject fails the ship gate's naming check.
  ([detail](integrate-chunks-without-merge-commits.md))
- Make a test's temp dir inside run.sh's `$work` — its trap cleans up, and an
  `rm -rf` line in a heredoc trips the org's destructive-command hook.
  ([detail](test-temp-dirs-live-under-run-sh.md))
- A fixture writes every project file before it renders the README —
  the block links to files that exist, so a file added after goes stale.
  ([detail](fixture-files-before-the-render.md))
- A test's `url.<bare>.insteadOf` names the whole remote URL — git takes the
  longest match, and this machine's global config rewrites github.com.
  ([detail](insteadof-longest-match-wins.md))
- A guard over a CLI reads every spelling that CLI's parser accepts —
  aliases, abbreviated long options, bundled short flags,
  `-F=path`, a `+` refspec — and git and gh differ.
  ([detail](guard-every-spelling-the-parser-accepts.md))
- An agent's `tools:` pattern like `Bash(git diff *)` grants the whole tool —
  scope it with a PreToolUse hook on `agent_type`, and probe it headless.
  ([detail](agent-tools-patterns-are-not-enforced.md))
- A skill's `allowed-tools` must cover every command its subagents run, or
  `-p` refuses them; a guard that blocks an agent says what to use instead.
  ([detail](skill-allowed-tools-cover-its-subagents.md))
- A check that depends on something the diff removes says to read the removed
  (`-`) lines, or the reviewer calls the function unchanged.
  ([detail](reviewers-skim-deleted-lines.md))
- A command guard allow-lists the raw text's characters before tokenising —
  a `#` comment can swallow the newline between two commands, and an
  unquoted brace or glob turns one token into several words.
  ([detail](comments-can-swallow-the-separator.md))
- Never pipe into `grep -q` under `pipefail` — an early match SIGPIPEs the
  writer on text over 64 KB and the pipeline reads as a miss; use a here-string.
  ([detail](grep-q-under-pipefail.md))
- A scratch copy is not a sandbox — the code under test still writes its tools'
  config under `HOME`; point `HOME` and the XDG dirs inside the copy.
  ([detail](scratch-copy-is-not-a-sandbox.md))
- An agent's Bash calls start fresh and `VAR=x cmd` covers one command — put a
  multi-step proof in one call, `cd <literal path> && export …`, joined by `&&`.
  ([detail](agent-bash-calls-start-fresh.md))
- A command-text hook fences commands, not code — it stops a nested shell or an
  inline `-c`, not what a program it allows then does; say so and use a real sandbox.
  ([detail](a-command-hook-fences-commands-not-code.md))
- Before recording a spec's drafted decisions, check them against active entries
  added since it was written — a dependency's build can change its premises.
  ([detail](check-a-spec-against-decisions-made-since.md))
- A verifier rule the reviewer pre-empts never fires in the seeded run — prove it
  with a one-verifier headless probe on the same claim.
  ([detail](probe-a-rule-the-pipeline-never-reached.md))
- zsh does not word-split `for c in $list` — replay git history from a script
  file run with bash, behind a backup branch.
  ([detail](zsh-does-not-split-a-for-list.md))
- `run.sh | tail -1 && git commit` gates on tail, not the tests — run the suite
  unpiped and check its exit code before committing.
  ([detail](a-pipe-hides-the-test-exit-code.md))
- Parallel sessions in one checkout switch each other's HEAD — build in your
  own `git worktree`, and read exit 142 under load as a timeout, not a verdict.
  ([detail](parallel-sessions-share-one-head.md))
- Branch a slice from `main` by name, never a bare `switch -c` — another
  session can move a shared checkout's HEAD under you; while it is live, build
  in your own worktree.
  ([detail](branch-from-main-by-name.md))
- When `main` moves under an open PR, merge it in with a conforming
  subject — a rebase needs a force push the hook blocks.
  ([detail](merge-main-when-it-moves-during-ship.md))
- A guard reads the branch or staged diff where the command runs, trusting a
  `cd` only in an `&&` chain; an unknown dir checks the cwd and the project dir.
  ([detail](read-state-where-the-command-runs.md))
- An Edit or Write on a Markdown file here gets reformatted by an outside
  hook — check `git diff` and restore what you did not mean to change.
  ([detail](markdown-edits-get-reformatted.md))
- Resolve a `DECISIONS.md` merge conflict by rebuilding it — base file plus
  the branch's new entries — then run `decisions.py check`.
  ([detail](rebuild-decisions-on-a-merge.md))
- With several slices Built, pass the spec path to `verify-ship-gates.sh` and
  read its `Spec:` line — with no argument it gates the first Built spec.
  ([detail](name-the-spec-when-several-are-built.md))
- A spec's backfill list goes stale before build — run the built check over
  the live docs, untracked ones included, and backfill what it prints.
  ([detail](recompute-a-backfill-list-at-build.md))
- An e2e that needs code from more than one chunk cannot be built in
  parallel — build the harness first, then those chunks serially.
  ([detail](e2e-spanning-two-chunks-builds-serially.md))
- A skill's e2e that runs git itself never meets the hooks the skill will —
  feed each guarded step's command to its hooks, in the state it runs in.
  ([detail](run-a-skill-step-through-its-guards.md))
- A gate with no test of its own may never have run — give every gate script
  a test, and parse it with macOS's /bin/bash -n before trusting it.
  ([detail](a-gate-with-no-test-may-never-have-run.md))
- An edit holding attack strings for a guard test can get no verdict from auto
  mode — ask the user, then splice it in from a scratchpad heredoc.
  ([detail](attack-strings-stall-the-edit-check.md))
- A gate that greps a file it cannot read sees no match and passes —
  read every file once where an error fails, then grep only what was read.
  ([detail](grep-cannot-read-is-a-miss.md))
- Pass a caller's pattern to grep with `-e` — a pattern that starts with `-`
  is read as an option, and `expect_no_match` then passes without a word.
  ([detail](a-dash-pattern-is-a-grep-option.md))
- A skill with `disable-model-invocation: true` starts only when the user types
  it — read the frontmatter before a design lets Claude start one.
  ([detail](user-only-skills-cannot-be-chained.md))
- A test's `section()` stops at a `## ` line inside a code fence — check a line
  under a fenced example against the whole file.
  ([detail](section-stops-at-a-fenced-heading.md))
- Copy the spec template's bold labels as they are — `verify-ship-gates.sh`
  greps `**Proof it works**`, and a new name reads as a missing line.
  ([detail](template-labels-are-gate-keys.md))
- A hook reads a file option's path as written — `$(…)` arrives unexpanded and
  reads as no file; pass the literal absolute path, and prove the hook reads it.
  ([detail](hooks-read-the-path-as-written.md))
- Find a section by its whole heading line, `\n## X\n` — an inline mention in
  backticks matches first, and a slice with end before start duplicates text.
  ([detail](find-a-section-by-its-heading-line.md))
- Run a new parser or renderer on the repo's real docs before the PR, and read
  the output — fixtures hold the text you thought of, not what stages write.
  ([detail](render-the-real-spec-before-shipping.md))
- `shlex` is quadratic on a long word, and a timed-out hook lets the call through
  — time a guard at two input sizes before you set its test's alarm.
  ([detail](shlex-is-quadratic-on-a-long-word.md))
- A guard's fallback is safe only for input that cannot run — a command that
  runs, sent down it, gets the full check or a block, never a weaker one.
  ([detail](a-fallback-is-safe-only-for-what-cannot-run.md))
- In a script with `pipefail`, never pipe text into `grep -q` — an early exit
  gives the writer SIGPIPE, and a match reads as a miss. Use `<<<"$x"`.
  ([detail](pipefail-turns-an-early-grep-exit-into-a-miss.md))
- Take `main` into a slice branch before appending to `DECISIONS.md`, and give
  the merge a `chore(git):` subject — the naming gate reads merges too.
  ([detail](reword-a-merge-from-main.md))
- An option walk must know every option that takes a value, including the ones
  it ignores, or one of them eats the option it reads.
  ([detail](an-option-table-lists-every-value-option.md))
- A slice that changes only prompt text gets its red tests from the text
  checks; its e2e may pass first, and the report says why.
  ([detail](a-prompt-only-e2e-passes-first.md))
- Search for a heading as a whole line, `\n## Name\n`, never as text — a
  diagram label can end with the same words.
  ([detail](anchor-a-heading-search-to-the-line.md))
- Do not copy the port of a tool the design copies — the user may run it.
  Check the port is free at pause 3, and check a server by what it serves.
  ([detail](a-borrowed-default-port-collides.md))
- When a plan edits prompt text that another test pins word for word, give that
  test to the same chunk.
  ([detail](pinned-sentences-bend-new-text.md))
- Python stdio is cp1252 on Windows, and print() ends lines with `\r\n`. Set
  UTF-8 for text that crosses a pipe, and strip `\r` in bash.
  ([detail](python-stdio-is-not-utf8-on-windows.md))
- Git Bash rewrites a path-like argument or env value for a native program;
  pass Windows paths you made with `cygpath -m`, and match echoed paths by tail.
  ([detail](git-bash-rewrites-paths-for-native-programs.md))
- A Node script that drives a browser must `process.exit` after its output
  flushes, and its e2e needs a wall-clock limit.
  ([detail](node-cdp-scripts-exit-explicitly.md))
- Git Bash's grep strips a CR before it matches, so a grep for `\r` passes
  on CRLF text; test for a CR with a bash pattern.
  ([detail](git-bash-grep-cannot-see-cr.md))
- Write a Decided alone row's Chose, Other and Undo labels as plain text —
  pr_body.py leaves a bold label's `**` in the PR table.
  ([detail](decided-alone-labels-are-plain.md))
- On Windows, compare test counts in a fresh worktree — an old clone keeps its
  CRLF files after the LF rule, and they fail checks the code passes.
  ([detail](old-clone-keeps-crlf.md))
- Write code that holds a backslash with the Write tool — the Bash tool turns
  a `\\` into one `\` before bash sees it, even in a quoted heredoc.
  ([detail](bash-tool-collapses-double-backslash.md))
- On Windows, apply a seed patch that has an empty-file entry with
  `patch -p1` — `git apply` refuses that entry.
  ([detail](empty-file-patch-needs-patch-p1.md))
- A seeded pentester run can be stopped by the safety classifier — keep a
  prompt-text check for the same rule, and record a stopped run with its
  request ID. ([detail](seeded-pentests-can-be-stopped-by-the-classifier.md))
- A chunk-builder with a new module, its tests and fixtures runs out of its 60
  turns — tell it to commit after each step, and check its worktree before you
  resume it. ([detail](chunk-builders-run-out-of-turns.md))
- Before `/build` branches, check the current branch and branch from `main` by
  name — another session in the same checkout can move it under you.
  ([detail](shared-checkout-moves-under-you.md))
- Let a helper subshell end by itself — one killed just after its fork can run
  the parent's EXIT trap and delete the shared work folder.
  ([detail](killed-subshell-runs-exit-trap.md))
- Put `noglob` in `MSYS` when native Windows code starts a Git Bash program —
  it expands `{a}`, `*` and `[..]` in its arguments.
  ([detail](git-bash-from-native-globs-args.md))
- An `os.sep` fix passes on Linux before and after; take the red from a Windows
  run, and check a new test by making the line write `\` on purpose.
  ([detail](an-os-sep-fix-cannot-fail-on-linux.md))
- Copy an outside tool's config files to a private scratch file before a spike
  runs the tool for real — Strix 1.4.1 erased the user's keys on its first run.
  ([detail](back-up-a-tool-config-before-a-spike.md))
- A lib module that `release.py` loads by path loads its own siblings by path
  too — a plain import breaks where a test loads `release.py` from elsewhere.
  ([detail](a-module-loaded-by-path-loads-siblings-by-path.md))
- A refused board publish can be another session's live gate card — read
  which stage published it, and serve locally instead of overwriting it.
  ([detail](one-board-many-sessions.md))
- A newline in a grep pattern makes two patterns that each pass alone — check
  that one line follows another with `grep -A1`, not one pattern.
  ([detail](a-newline-in-a-grep-pattern-is-two-patterns.md))
- A test that runs `cut` needs the fake `gh` on PATH, or `cut` asks the real
  GitHub and fails its gate before the pentest check.
  ([detail](a-cut-test-needs-a-fake-gh.md))
- A CI runner has no git identity — each test commit or merge passes
  `-c user.name`, and `user.useConfigOnly=true` shows the gap locally.
  ([detail](a-ci-runner-has-no-git-identity.md))
- Signal a process group only after `ps -o pgid=` shows the pid leads it — a
  group kill that should fail can reach the test file itself.
  ([detail](a-group-kill-can-reach-the-caller.md))
- Run a hook script by hand with `</dev/null` — it reads its payload from
  stdin first and waits forever on an open one.
  ([detail](run-a-hook-script-with-no-stdin.md))
- A path built from an environment variable is relative wherever the variable
  is unset — build it with each variable unset on each OS before calling it
  absolute.
  ([detail](an-env-path-is-relative-where-the-var-is-unset.md))
- When a fix adds a stricter copy of a pattern for one call site, grep every
  other use of the original and fix it too, or say why it is safe.
  ([detail](a-stricter-twin-belongs-on-every-path.md))
- A parser that recurses on its input turns RecursionError into the error its
  callers catch — test it past 1000 levels.
  ([detail](a-recursive-parser-must-fail-as-a-parse-error.md))
- A matcher widened to add blocks must keep every old output — check old
  lines are a subset of new, and probe the new trigger just before the old one.
  ([detail](widening-a-matcher-can-swallow-the-real-match.md))
- A scratch git probe must name its repo with `-C` or stop when `cd` fails
  — a newline-joined script fell back to the real repo and force-pushed main.
  ([detail](scratch-commands-must-stop-when-cd-fails.md))
- Probe a guard with its inputs in a scratchpad file — the installed guard
  reads the raw Bash text and blocks the probe itself.
  ([detail](probe-a-guard-from-a-file.md))
- When removing a feature, grep for its nouns ("published page", "the board")
  as well as its step phrases — the steps go and the descriptions stay.
  ([detail](search-a-removed-feature-by-its-nouns.md))
- A Write or Edit hook never sees a file that Claude writes with Bash — back
  such a check with the Stop hook, and log hook starts in a spike.
  ([detail](a-file-hook-misses-bash-writes.md))
- Compile a pattern once for each row when a user can grow the list — past
  about 512 rows, Python's cache recompiles them on every line.
  ([detail](compile-a-pattern-once-per-row.md))
- To ask whether a path is on a commit, use `git ls-tree`, not
  `git cat-file -e` — cat-file exits 128 for a missing path and a git failure.
  ([detail](cat-file-cannot-tell-missing-from-broken.md))
- A new-doc check on a branch stacked on unmerged slices also judges their
  specs — run it over every doc that `stop_scope.py` lists before finishing.
  ([detail](a-stacked-branch-judges-its-parents-docs.md))
- A change to `pr_body.py render` or to skill text breaks the tests that pin
  them word for word — grep the tests for the script and the old sentences.
  ([detail](render-output-is-pinned-in-other-tests.md))
- A check on a command's program word needs a splitter that goes on past
  `$( )`, `<( )` and backticks and drops `(( ))` words — replay logs to see it.
  ([detail](program-word-rules-need-substitutions.md))
- Read a file into a name before you open it for writing — `open(p, "w")`
  in the same line as the read empties the file first.
  ([detail](open-for-write-empties-before-read.md))
- A seeded clean twin must be shippable code, with tests and an in-scope spec
  — otherwise the review is right to report it, and the goal fails.
  ([detail](a-clean-twin-must-be-reviewed-clean.md))
- A judgement-call claim needs the same test in the reviewer and the verifier
  — the verifier never sees the reviewer's text.
  ([detail](finder-and-verifier-share-one-test.md))
- Work on a slice in its own worktree — another session can switch the main
  checkout to its branch, and your commit lands there.
  ([detail](shared-checkout-can-switch-under-you.md))
- A crash in the target guard's checker exits 0 — test a new path with a
  form that must be blocked, not one that must pass.
  ([detail](target-guard-crash-passes.md))
- A new secret pattern matches the code and tests that hold it — run the new
  scan on its own staged diff before the commit.
  ([detail](a-new-secret-pattern-matches-its-own-source.md))
