# Changelog

All notable changes to this project are documented in this file. The format is based
on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres
to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `/review` now checks for code that breaks only at a larger size: one database query, HTTP request, subprocess or file open for each item in a loop, a check-then-write that two runs at the same moment can both pass, and state that only grows. Each finding gives the count at the size the spec's Load row names and at 10 times it. With no Load row, the pattern is a lead for you to check, and it never blocks `/ship`.
- Each `/review` finding now lists the steps its failing case rests on, and marks each one read, with the line or command the reviewer saw, or guessed. You see which steps to check by hand. The verifier never sees the steps, so it still judges each finding blind.
- `/review` now lists up to five code smells in the changed code under "Worth a look": long functions and long parameter lists against their file's own median, copied logic, feature envy and shotgun surgery. A verifier checks each one, a rule in the repo's CLAUDE.md or an active decision wins, and a smell never blocks `/ship` and is never fixed.

### Security

- zuko's delete guard missed a recursive `rm` of the home folder or `/` written as `${HOME:-x}`, `${HOME:?}` or `${HOME:-${TMPDIR}}`, as a brace such as `{/,}` or `/{h..h}ome/jane`, or with a glob or bracket in a middle part, such as `/h*/jane` or `/[^x]ome/jane`. It now reads each of these as bash does, and blocks them.
- During a live pentest, zuko's target guard missed a curl behind a wrapper with options such as `timeout 5` or `sudo -u root`, after a shell keyword, or piped into a shell, and it let `ssh`, `git clone`, `socat` and other network tools reach any host. It now judges each curl, wget, httpie and nc by its host, and blocks the other network tools and each command whose program or script it cannot read.
- zuko's git and delete guards missed a command that a shell reads on stdin, such as `bash <<<'git push --force origin main'` or a heredoc into `bash`, and a word in `$'...'` or `$"..."` quotes, such as `git $'\x70ush' --force origin main`. They now read each of these as bash does, and block a shell that runs another program's output, such as `curl ... | sh`.
- During a live pentest, zuko's target guard read `curl "http://127.0.0.2:8082#@127.0.0.1:5000/"` as a request to 127.0.0.1, and let a request leave the target through a second host, `-L`, a proxy variable, a `~/.curlrc`, `python3 -` or `/dev/tcp`. It now reads the host curl connects to, blocks each of these ways off the host, and blocks lynx, pwsh, deno and seven more network tools. If you keep a proxy or a `~/.curlrc`, the live pentest's curls need `--noproxy` or `NO_PROXY`, and `-q`. A wget in that window needs `--max-redirect=0`.
- zuko's pentester fence missed a variable that makes an allowed command run a program, such as `GIT_EXTERNAL_DIFF`, `LD_PRELOAD`, `NODE_OPTIONS` or a `PATH` with a folder that is not a system folder, any git beyond `git init` in its scratch copy, and an interpreter option placed before the script, such as `python3 e.py -m`. It now blocks each of these, and in the repo it blocks every `NAME=value` word. In the scratch copy, the pentester can run git only as `git init`.
- zuko's secret scan missed a key or password in an unquoted `key=value` line (`password=`, `API_KEY=`, `secret:`), a live Stripe key, a GitHub `gho_`, `ghs_`, `ghu_` or `ghr_` token, an AWS `ASIA` session key, and a password in a connection URL such as `postgres://user:password@host`. It now blocks each of these. A value that names its secret, such as `${DB_PASSWORD}`, still passes, and so does a Stripe test key.
- zuko's ship check missed a choice that Claude made without you when its ledger row had a pipe in its text, a Status in another case or with marks around it (`decided alone`, `**Decided alone**`), a missing cell, or an `o7` ID, and the PR body then said "Nothing was decided without you." `/ship` now fails on such a row and says which row and how to write it.

## [2.8.0] - 2026-11-30

### Added

- zuko checks the words in each shape and spec right after Claude saves it, and again at the end of the turn. A zuko label such as "ledger" used alone, a metaphor, a hard word, or a decision number before its plain words is sent back to Claude to fix. The words live in a table in `voice.md` that you can extend.
- zuko's word check also reads your own STE words file at `~/.config/zuko/ste-words.tsv`, kept outside every repo, and gives the STE word for each word that STE does not approve. Software words on a keep list in `voice.md`, such as commit and merge, pass, and each session start says whether the file was read.
- `/shape` now asks until each idea has a goal and a short list of Done when points, reads them back to you, and locks them. Each spec copies the goal, and each stop from `/shape` to `/ship` opens with it. A new shape or spec with no goal fails the check at the end of the turn.
- Each stop from `/shape` to `/ship` now prints the same four parts: the goal, where the work is, what you need to decide, and the next command. Each shape and spec opens with the same brief, and each stage keeps it current. A new shape or spec with no brief fails the check at the end of the turn.
- zuko now explains a hard idea as one real example, walked step by step, then one analogy and where the analogy stops working. A check right after each save fails a new Interface or Approach section that has no numbered steps or no analogy.
- `/ship` now checks each Done when point of the idea's goal. When every slice that serves a point has shipped, it shows you the proof and asks you to confirm the tick. Otherwise it writes which slice still owes the point. The PR body gets a table of each scenario with its test and the point it serves, and `/status` says how many points are met.

### Removed

- zuko no longer publishes a claude.ai idea board, hub page or spec page. Each stage prints its whole stop in the terminal instead, and the PR body ends with the spec path alone.

### Security

- zuko's force-push and commit-on-main guards missed a `git push --force` or a commit on `main` written after a heredoc whose delimiter they could not read, such as `<<E-F` or `<<'E-F'`, after a newline inside a quoted argument, or after `--attr-source`, `--config-env` or `--shallow-file` and its value. They now block each of these.
- zuko's git guards missed a git call that bash runs inside another command. This covers a `$( )` or backticks inside double quotes or a heredoc body, and the string given to `bash -c` or `eval`. The guards now read each of these and block a force push, a commit on `main`, a secret or an attribution line there, as they do at the top level.
- zuko's git guards missed a git or gh call run by its path, such as `/usr/bin/git` or `git.exe`, and a git call run through an alias set on the command line with `-c alias.NAME=...`. They now read each of these, and refuse an alias whose value the command does not show.
- zuko's pentester fence let a `tar` in the repo run a program through an option such as `--to-command`, `--checkpoint-action` or `-I`. The fence now blocks each tar option that runs a program, reads options from a file or reads a remote archive.
- zuko's secret scan read only the staged diff, so `git commit -a`, `git commit <path>` and a file marked `-diff` could commit a key unchecked. It now scans what each commit takes, as plain text.
- zuko's commit-on-main guard checked only `git commit`. On `main` it now also blocks `merge`, `cherry-pick`, `rebase`, `pull`, `revert` and `am`. Use `git pull --ff-only` or `git merge --ff-only` to update `main`.
- zuko's commit-on-main guard missed a commit after `git checkout main` or `git switch main` in the same command, and a commit in a directory it could not work out. It now checks both.
- zuko's force-push and commit-on-main guards missed an alias or a `remote.*.push` refspec saved in git's config, and a push that deletes `main` on the remote. They now read git's config and block each of these.
- zuko's attribution guard missed a co-author line added with `git commit --trailer` or `git tag --trailer`, and the message of `git merge -m`. It now reads each of these.
- zuko's delete guard missed a recursive `rm` of `/`, a top-level folder or a home folder when the command split or spelled out the flags, quoted the path, used `$HOME`, a glob or a trailing slash, or ran rm by its path, inside `bash -c` or through a git alias. It now blocks each of these.
- Known low issue: A06:2025 Insecure Design in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.8.0/report.md.
- Known low issue: A06:2025 Insecure Design in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.8.0/report.md.
- Known low issue: A06:2025 Insecure Design (CWE-693) in plugins/zuko/scripts/block-pentest-target.sh; see docs/security/v2.8.0/report.md.
- Known medium issue: A06:2025 Insecure Design (CWE-1286) in plugins/zuko/scripts/block-pentest-target.sh; see docs/security/v2.8.0/report.md.
- Known medium issue: A06:2025 Insecure Design (CWE-693) in plugins/zuko/scripts/block-pentest-target.sh; see docs/security/v2.8.0/report.md.
- Known low issue: A06:2025 Insecure Design (CWE-693) in plugins/zuko/scripts/block-pentest-target.sh; see docs/security/v2.8.0/report.md.
- Known medium issue: A06:2025 Insecure Design (CWE-184) in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.8.0/report.md.
- 8 leads need validation; see docs/security/v2.8.0/report.md.

## [2.7.0] - 2026-11-10

### Added

- Each PR to `main` runs the test suite on Windows and Linux, and a PR whose suite fails on either OS cannot merge.
- `/review` lists each lead it traced but could not settle, such as a Windows-only path reviewed on Linux, under Needs validation with the one unknown fact and a check you can run. The PR body shows it, and it never blocks `/ship`.

### Security

- On Linux and macOS, the rendered drift check ran a `Google/Chrome/Application/chrome.exe` from the project folder in place of the installed Chrome, in `/spec` pause 2 and `/design`. It now starts a browser only from an absolute path.
- On Windows, the rendered drift check ran a `taskkill.exe` from the project folder each time it stopped Chrome, in `/spec` pause 2 and `/design`. It now starts the `taskkill.exe` in `System32`.
- A Python file such as `json.py` at the root of a project, or on `PYTHONPATH`, ran from zuko's hooks at each Bash call, edit and stop, on every OS. It could also make a guard let a blocked command through, such as `git push --force origin main`. The hooks now run Python in isolated mode and never import from the project folder.
- On Linux and macOS, the release pentester's fence let it write a file next to its scratch copy in `/tmp`, outside the folder it may write to. The fence now blocks that write, and still blocks each Git Bash path it blocked before.
- Known medium issue: A06:2025 Insecure Design (CWE-436) in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.7.0/report.md.
- Known medium issue: A06:2025 Insecure Design (CWE-436) in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.7.0/report.md.
- Known medium issue: A06:2025 Insecure Design (CWE-436) in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.7.0/report.md.
- Known medium issue: A06:2025 Insecure Design (CWE-436) in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.7.0/report.md.
- Known low issue: A06:2025 Insecure Design (CWE-436) in plugins/zuko/scripts/lib/git-command.py; see docs/security/v2.7.0/report.md.
- 11 leads need validation; see docs/security/v2.7.0/report.md.

## [2.6.0] - 2026-11-09

### Added

- zuko is now under the MIT licence: anyone may use, change and share it, as long as the licence and copyright notice stay with it.
- The design stages use taste skill v2.1.5: /design-system deals its candidate directions from the skill's direction library, and /spec and /design check each preview with its browser inspector. When Node is missing, zuko offers to install it, and a skipped inspector always says why.
- The taste skill stays pinned to its tag, and each design stage says when a newer release is out, so the skill moves only when you edit skills-lock.json.
- /spec and /design now open each preview in a headless browser, in light and dark, and stop it when a colour, font size, font family or corner radius is not one of your design system's tokens. This catches what the source check cannot see, such as rgb() colours, shadcn classes and styles that a script sets.
- The release pentest now also hunts with Cloudflare's attack classes that fit the code in the release, such as prompt injection in an agent or a plugin that changes what a tool may do. The security report names each class file it assessed, and each one it skipped with the reason.
- /release tells you when Cloudflare changed one of the copied class files after the pinned commit. The pentest still uses the pinned copy, so the files change only when you copy them again.
- The release pentest now keeps each lead that it traced but could not prove, such as a hole in a Windows-only branch on a Linux release. The security report lists each lead under Needs validation with the one fact that settles it, and the terminal shows how to check that fact. A lead never blocks a release, and the release notes give only the number of leads.
- Each release pentest now records the files it checked in `docs/security/coverage.md`, and also checks up to 10 files that no pentest has checked yet, so code older than the last tag gets covered over a few releases. `/release` prints how many files a pentest has checked, and stops before it writes anything when it cannot read the ledger.
- With your own LLM key and Docker, `/release` now also runs Strix, a second AI attacker, on a copy of the release, next to the zuko pentester. zuko's verifier checks each Strix finding: a confirmed critical or high blocks the release, and one it cannot confirm goes under Needs validation. Each run is capped at $10 and 30 minutes. With no Strix, zuko offers to install a pinned version, and a skip always says why.
- When the release pentest targets a staging URL, Strix can now attack the running app on it too, in the same $10 run. `/release` asks each time, names the host, and says that zuko cannot hold Strix to that host or to reads, so it may change or delete data there. Only `yes` sends it. A localhost target keeps Strix to the code.

### Fixed

- On Windows, a new install of zuko now gets its scripts and skills with LF line ends, as on Linux and macOS. An install made before this fix keeps its CRLF files after an update: remove the marketplace and add it again once, with `/plugin marketplace remove dzafran-claude-plugins` and then `/plugin marketplace add dzaffren/claude-plugin`.
- On Windows, the commit guards now read Git Bash paths such as `/tmp/...` and `/c/...`, so a Claude trailer in a message file and a commit straight onto `main` in another repo are blocked, as on Linux and macOS.
- The attribution guard blocks a commit, tag, release or PR message that it cannot read, on every OS: a missing file, a `$VAR` path, a file that the same command writes, or a message from stdin. Write the file in a separate Bash call, or give the message inline.
- On Windows, the pentester can run its proofs in its scratch copy, so a Windows release pentest can prove a finding.
- On Windows, zuko's scripts now write UTF-8 with LF line ends, as on Linux and macOS. The board renders instead of crashing, the PR body and the session-start decisions show `·`, `×` and `→` correctly, and the release guard reads file names with accents.
- The release pentester now runs the code under test through its own entry point, such as `python3 -m yourpkg.cli`, so it can prove a finding instead of dropping it when the fence refuses `python3 -c`.
- On Windows, `/release` runs your test command in Git Bash and not in WSL's bash, and zuko finds `gh` on PATH as Git Bash does, so a test's stand-in `gh` answers in place of the real one.
- On Windows, the board names the stage that last updated it, such as `/spec export-csv pause 1`, in place of `C:/Program Files/Git/spec export-csv pause 1`. When another program holds port 4751, `board.py serve` now stops, so the stage opens the board file instead.
- On Windows, zuko now writes paths with `/`, as on Linux and macOS: in the decisions it seeds from ADRs into `DECISIONS.md`, in the spec gate messages, in the board's Replay and in `/release`. The release commit of a repo with a nested plugin, such as zuko's own, now gets past the main-branch guard on Windows.

### Security

- On Windows, a secret staged in a repo that a commit reached through `cd /tmp/...` or `git -C /c/...` was not scanned. The secret scan now checks it.
- On Windows, a `git.exe` or `cygpath.exe` at the root of a project ran from zuko's hooks and gates in place of the real one, as soon as a session in that project stopped. zuko now starts each program from PATH only, and a program that is not on PATH fails as not found.
- Known low issue: A01:2025 Broken Access Control · ATTACK-CLASSES Resource and file handling in plugins/zuko/scripts/scope-pentester-bash.sh; see docs/security/v2.6.0/report.md.
- Known low issue: A03:2025 Software Supply Chain Failures in skills-lock.json; see docs/security/v2.6.0/report.md.
- Known low issue: A01:2025 Broken Access Control (CWE-59) in .agents/skills/design-taste-frontend/scripts/inspect.mjs; see docs/security/v2.6.0/report.md.
- Known low issue: A01:2025 Broken Access Control (CWE-22) in .agents/skills/design-taste-frontend/scripts/scenes.mjs; see docs/security/v2.6.0/report.md.
- 14 leads need validation; see docs/security/v2.6.0/report.md.

## [2.5.1] - 2026-10-28

### Security

- A shape's slice name can no longer make the idea board read a file outside docs/specs and publish part of it. The board now refuses a slice name with a / or \, and says which one.

## [2.5.0] - 2026-10-27

### Added

- Each idea now has one board page that shows its slices in order, where each one stands, its diagrams and the choices it made, and every stage keeps it current.
- At each /spec pause and at the end of /shape, the board shows a gate card: what waits for your approval, what you already agreed to, and what changed since the last stop. The terminal then prints only the board link, one picture and the questions.
- Each built slice on the board now shows its scenarios next to the tests and files its spec names, and the choices made without you. Each PR body links the board.
- The hub page now lists every idea with its board link, how many of its slices shipped, and a mark for each slice. /shape publishes the hub too, so a new idea shows the same day.
- Each board now has a Replay strip. It steps through every commit that changed the idea's shape or specs, oldest first, and shows when each slice moved and what changed. For a squash-merged PR, it reads the PR's own commits from GitHub.
- A turn that leaves a code block open in a spec or shape now ends with a failed spec gate that names the line, so a broken doc can no longer hide the sections after the block.

### Fixed

- The v3 release idea no longer shows five shipped slices as Not started on its board. Its shape now names each of its 14 specs.

### Security

- Known low issue: A01:2025 Broken Access Control in plugins/zuko/scripts/lib/board.py; see docs/security/v2.5.0/report.md.

## [2.4.3] - 2026-10-13

### Fixed

- /ship now marks a slice Shipped inside the slice's own PR, so a slice no longer needs a second PR after the merge that only changes its status.

## [2.4.2] - 2026-10-13

### Fixed

- A value option such as `-B next` in `gh pr create`, or `--target` in `gh release create`, no longer hides a PR body or release notes that sign Claude's name from the attribution hook. The hook now knows every option of both that takes a value.

### Security

- A force push, a commit on main or a staged secret can no longer pass the guards when the machine is slow. A guard that piped text into a check could read a match as a miss; each check now gets its text in one piece.
- A heredoc inside a double-quoted `$( )` or backticks, with a quote in its body, no longer hides a force push or a commit on main from the guards. The guards now block such a command, and the block says why. The usual `git commit -m "$(cat <<'EOF' ...` form still works, and its message is still checked.
- A `<<` inside `(( ))`, `$(( ))`, `$[ ]` or `${ }`, where bash reads a shift and not a heredoc, no longer hides a force push or a commit on main from the guards. The guards now block such a command, and the block says why.
- Released without pentest: The pentester run was stopped by a safety classifier before it attacked the parser and hooks. Each of the four fixes in this range was reviewed with bypass inputs run against bash, and every review finding is fixed and tested.

## [2.4.1] - 2026-10-13

### Fixed

- A PR body that /ship replaces with `gh pr edit`, and a merge commit message from `gh pr merge`, can no longer sign Claude's name. The attribution hook now reads both, as it already read `gh pr create`.

### Security

- A comment, an unclosed quote or an unclosed heredoc no longer hides a force push or a commit on main from the guards. A command the guards cannot read is now blocked, and the block says why. A comment with an apostrophe, such as `# it's done`, no longer stops the guards from reading the command.

## [2.4.0] - 2026-10-13

### Added

- zuko writes to the ASD-STE100 rules for Simplified Technical English: 20 words or fewer in an instruction, and 25 or fewer in a description. Every stage and agent, /status included, reads these rules, and a project's own CLAUDE.md writing rules still win.
- At each /spec and /shape pause, zuko asks every open question and assumption in the question prompt, with the recommended answer first. An unproven claim offers /poc first. A pause is approved only when no row is Open.
- /build and /review run to the end without stopping to ask. Each choice they make alone is a Decided alone row in the spec, which does not block. A blocker, such as a missing secret, ends the run at the end, not in the middle.
- /ship opens each PR with the choices that zuko made without you, then the review result, then what ships. The choices and the review come from the spec, so a new session gives the same PR. On a GitLab origin, /ship prints the body for you to paste. The ship gate fails a choice with no way to undo it, and a spec that /review never recorded.

### Fixed

- /release no longer stops about half the time on a verifier-guard test that took 20 seconds on a long command.
- Claude is no longer sent back at the end of a turn to fix runbooks, other tools' specs, or old specs the work never touched. The end-of-turn checks now look only at zuko specs and shapes this branch or the working tree changed.
- A spec the end-of-turn open-items check cannot read now fails the check, instead of passing as if it had no open rows.

### Security

- A Bash command over 64 KB is now blocked at once. Before, a guard took up to 21 seconds to read one, and a guard that runs past its timeout lets the command through. Put a long text in a heredoc or a file; a heredoc body does not count.

## [2.3.1] - 2026-10-07

### Security

- The release commit's pass onto main covers only the files /release staged; a crafted message could add more files to that commit, and no longer can.
- The force-push guard now blocks the other ways git spells a force push: a + before the branch name, -f bundled with other short flags, --mirror, and braces or globs the shell expands into one of these.

## [2.3.0] - 2026-10-06

### Fixed

- /release makes its own release commit on main again. The main-branch guard lets through exactly the commit release.py cut prepared, staged in the call before it, and still blocks every other commit on main.
- The design drift check that /spec, /design and /review run now works with macOS's default bash; before, it stopped with a syntax error and checked nothing.

### Security

- The guards on git commit, the force-push and secret checks among them, now block a command whose hook input they cannot read, instead of letting it run unchecked.
- The design drift check reports a scanned file's name as text; a crafted name could make it write a file.
- The pentester's shell fence no longer allows awk, sed, sort, uniq or file; through them the pentester could run a shell or overwrite files in your repo.
- Known low issue: A05:2025 Injection in plugins/zuko/scripts/lib/release-commit.py; see docs/security/v2.3.0/report.md.

## [2.2.0] - 2026-10-05

### Added

- /ship writes plain-language lines to CHANGELOG.md for every feature or fix, and the ship gate refuses a feature or fix branch that adds none.
- Onboarding creates CHANGELOG.md with a heading for each past release tag, or adds an [Unreleased] section to a changelog you already have.
- Commit subjects can mark a breaking change with ! before the colon, as in feat(config)!: read settings from invoice.toml.
- /release turns what you have shipped into a numbered version: it works out the number from the commits, moves the changelog lines under it, bumps the manifest versions, and tags and publishes a GitHub release.
- /review checks security against the OWASP Top 10:2025. Each security finding names its category and severity, and the report says which categories it checked and why it skipped the rest.
- The review's blind checker reads the diff with git itself, and a hook holds it to read-only git commands.
- /release pentests the code shipped since the last release before it cuts the version. A proven critical or high blocks the release, medium and low findings go in the release notes by severity, category and file, and skipping the pentest needs a typed reason.
- A hook holds the pentester's shell to its scratch copy: it cannot push, tag, reach the network with a command, or write outside the copy. For untrusted code, run Claude Code's sandbox as well.
- /review reports what a branch introduces, not only the lines it touches: a deleted check or a changed call is a finding, and removing a guard that a security fix added raises its severity one tier.
- /review treats silent failures as A10 findings, such as a swallowed error, a default returned on error, or retries that give up quietly, and flags auth or validation changed without a test change.
- /release can pentest a running web app, not just the code: it starts the app (or takes a staging URL you name), checks for broken access control and broken authentication with real requests, and a guard blocks any request to a host you did not name.
- The review's blind checker drops a finding for a defence only when it cites the file and line it read, and a confirmed security finding names who can exploit it and what they gain.
- A shape cannot be marked Shaped, or a spec Refined, while its ledger still has an Open question. A shape can hand a question to a later slice instead, and that slice's /spec picks it up as open.
- A hook blocks gh pr create when the PR body or title carries Claude attribution, as it already did for commits, tags and releases.
- /design-system is its own command for building or extending the product's design system; /design now designs screens only, and /design system tells you the new name.
- Diagrams in zuko's terminal replies are drawn in ASCII so they read in the terminal; specs and pages keep Mermaid.
- /shape NOV-125 starts the shape from that Jira ticket when Jira is connected: it reads the summary and description and asks only what the ticket leaves open.
- New specs and shapes end with a Glossary, and a turn that leaves a Draft or Refined spec, or a shape, using a listed term such as semver or SSRF without a glossary entry fails with the doc and the term named.
- /design-system takes a Figma frame link when Figma is connected and builds the brief from that frame's variables and styles, each token traced to its Figma variable.

### Fixed

- The ship gate no longer mistakes a Mermaid decision node, such as a diamond labelled origin host, for an unfilled placeholder, so specs can write diagram labels without quoting them.
- zuko's test helpers no longer misread text longer than 64 KB, so a check on long output passes or fails for the right reason.
- /release on a GitLab repo now says plainly that it supports GitHub only, instead of promising GitLab releases in a later slice.
- A commit made in another worktree is now checked on that worktree's branch, so zuko no longer blocks it as a commit on main, and a commit from a worktree onto main is blocked.
- The secret scan now reads the staged changes of the repo a commit runs in, so a secret staged in another worktree is caught.

### Security

- Known medium issue: A06:2025 Insecure Design in plugins/zuko/scripts/scope-pentester-bash.sh; see docs/security/v2.2.0/report.md.
- Known low issue: A05:2025 Injection in plugins/zuko/scripts/check-design-drift.sh; see docs/security/v2.2.0/report.md.
- Known low issue: A10:2025 Mishandling of Exceptional Conditions in plugins/zuko/scripts/block-dangerous.sh; see docs/security/v2.2.0/report.md.
- Known low issue: A10:2025 Mishandling of Exceptional Conditions in plugins/zuko/scripts/secret-scan.sh; see docs/security/v2.2.0/report.md.

[unreleased]: https://github.com/dzaffren/claude-plugin/compare/v2.8.0...HEAD
[2.8.0]: https://github.com/dzaffren/claude-plugin/compare/v2.7.0...v2.8.0
[2.7.0]: https://github.com/dzaffren/claude-plugin/compare/v2.6.0...v2.7.0
[2.6.0]: https://github.com/dzaffren/claude-plugin/compare/v2.5.1...v2.6.0
[2.5.1]: https://github.com/dzaffren/claude-plugin/compare/v2.5.0...v2.5.1
[2.5.0]: https://github.com/dzaffren/claude-plugin/compare/v2.4.3...v2.5.0
[2.4.3]: https://github.com/dzaffren/claude-plugin/compare/v2.4.2...v2.4.3
[2.4.2]: https://github.com/dzaffren/claude-plugin/compare/v2.4.1...v2.4.2
[2.4.1]: https://github.com/dzaffren/claude-plugin/compare/v2.4.0...v2.4.1
[2.4.0]: https://github.com/dzaffren/claude-plugin/compare/v2.3.1...v2.4.0
[2.3.1]: https://github.com/dzaffren/claude-plugin/compare/v2.3.0...v2.3.1
[2.3.0]: https://github.com/dzaffren/claude-plugin/compare/v2.2.0...v2.3.0
[2.2.0]: https://github.com/dzaffren/claude-plugin/releases/tag/v2.2.0
