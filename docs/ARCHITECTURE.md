# dzafran-claude-plugins · architecture

**Status:** Active · **Updated:** 2026-11-30 by /ship goal-check

## Context

```mermaid
flowchart LR
    U((developer)) --> C[Claude Code session] --> Z[zuko plugin] --> R[(target repo:<br/>specs, overview,<br/>learnings, code)]
```

## Components

```mermaid
flowchart LR
    SK[skills] --> RF[references]
    SK --> AG[agents]
    HK[hooks.json] --> SC[scripts]
    SK -- "run gates" --> SC
```

| Component  | Folder                     | Does                                                                  |
| ---------- | -------------------------- | --------------------------------------------------------------------- |
| skills     | `plugins/zuko/skills/`     | the stages a user runs: shape, spec, build, review, ship, release, helpers |
| references | `plugins/zuko/references/` | shared rules the stages read: voice, slicing, ledger, onboarding, OWASP, the goal format each stage opens with (`goal.md`), the four parts of each stop and of the brief at the top of each doc (`brief.md`), and a pinned copy of Cloudflare's attack-class files (`attack-classes/`) that the release pentester reads |
| agents     | `plugins/zuko/agents/`     | subagents for build chunks, blind review verification, and the release pentest |
| hooks      | `plugins/zuko/hooks/`      | binds scripts to Claude Code events (SessionStart, PreToolUse, PostToolUse, Stop)  |
| scripts    | `plugins/zuko/scripts/`    | guards and gates in bash and Python, the rendered drift gate that drives headless Chrome from Node (`lib/rendered-drift.mjs`, `lib/cdp.mjs`), the attack-class pin check (`check-attack-pin.sh`), the coverage ledger that `release.py pick` and `cut` read and write (`lib/coverage.py`), the Strix run that `release.py strix`, `strix-ready` and `strix-install` start, on its own copy of the release and, on a yes, a staging URL (`lib/strix.py`), the word check that runs after each save of a shape or spec and at Stop, with the user's own STE words file from `~/.config/zuko/ste-words.tsv` and a session start line that says whether it was read (`check-words.sh`, `lib/words.py`, `load-ste-words.sh`), the Stop check that fails a new shape or spec with no goal or no brief, the story check that runs after each save and at Stop, and the Done when states that `/ship` and `/status` read (`lib/goal.py`), the Windows PATH lookup that each program zuko's Python starts goes through, never the current folder (`lib/program.py`), and a bash test harness with a time limit for each file, which `.github/workflows/suite.yml` runs on each PR, on `windows-latest` and `ubuntu-latest` |
