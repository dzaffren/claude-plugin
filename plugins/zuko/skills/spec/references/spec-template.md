# {Slice name}

**Version:** v1 · **Status:** Draft · **Type:** {Feature | Bug | Enhancement | Technical | Skeleton} · **Project type:** {Web UI | API | CLI/Library | Data/LLM}

**Supersedes:** archive/{name}-v{N}.md _(delete on a first version)_
**Shape doc:** docs/specs/{idea}/shape.md _(delete if none)_
**Depends on:** {slice name, or None}

{Two sentences: what ships and why now.}

## Brief

_Updated {YYYY-MM-DD} by /spec {slice} pause {N}._

**Where we are**

- {One line for each change since the last stop.}

**Your call**

- {Each item that waits for the user, with its tag. None → None.}

**Next:** {one action or one command}

## Goal

**Locked:** {YYYY-MM-DD}, by the user after the read-back. Copied from the shape.

{The goal line, copied from the shape.}

Done when:

1. **{Point name}.** {The point, copied from the shape.} _This slice completes it._
2. **{Point name}.** {The point, copied from the shape.}

## Problem

{What is wrong or missing. Who feels it, how often. Real numbers where known.}

## Slice test

| Check                         | Result                                 |
| ----------------------------- | -------------------------------------- |
| Cuts every layer it needs     | {yes — screen, endpoint, table}        |
| One e2e test walks it         | {yes — the four scenarios below}       |
| Worth shipping alone          | {yes — a user can share a report}      |
| Fits (≤5 scenarios, ≤2 areas) | {yes — 4 scenarios, reports + sharing} |

**Path:** {full | light} — {one line why}

## User story

_(delete for bugs, technical work, and non-user-facing slices)_

As a {user}, I want to {action} so that {benefit}.

## Flow

```mermaid
flowchart LR
    A[Owner] -- clicks Share --> B[Share modal]
    B -- "POST /api/shares" --> C[(share_tokens)]
    C -- token --> B
    B -- copied link --> D[Recipient]
```

{One sentence reading the diagram out loud.}

## States

_(delete when the thing has no distinct states)_

```mermaid
stateDiagram-v2
    [*] --> Active
    Active --> Revoked: owner deletes report
```

## Acceptance criteria

```gherkin
Scenario: {happy path}
  Given {realistic starting state, with real values}
  When {action}
  Then {observable result}

Scenario: {error or edge case}
  Given ...
  When ...
  Then ...
```

## Scope

**In:** {…}

**Out:** {…} — {which later slice picks each one up}

## Interface

_(added at pause 2 — screens, endpoint shape, command surface, or contract)_

**Motion tier:** {0 | 1 | 2 | 3} _(UI only; tier 3 needs the budget below)_

**Components used:** {from the design system — names only, no new ones}

**Preview:** {path or URL}

{a story, as voice.md › "Stories" says: 1. 2. 3. steps, then **Like:** and **Where it stops:**}

## Technical plan

_(added at pause 3)_

### Approach

{Two or three sentences.}

Relies on: {what each DECISIONS.md entry says, then its number in brackets, as in: the Stop hooks judge only the docs this work touched (D35); or none}

```mermaid
flowchart TB
    subgraph client
        UI[ReportView]
    end
    subgraph server
        API["POST /api/shares"] --> DB[(share_tokens)]
    end
    UI -- report id --> API
```

```mermaid
sequenceDiagram
    participant U as Recipient
    participant A as API
    participant D as DB
    U->>A: GET /s/{token}
    A->>D: lookup token
    D-->>A: report id
    A-->>U: rendered report
```

{a story, as voice.md › "Stories" says: 1. 2. 3. steps, then **Like:** and **Where it stops:**}

### Changes

| File              | What changes | Why                  |
| ----------------- | ------------ | -------------------- |
| `path/file.ts:42` | {change}     | {scenario it serves} |

Reusing: {existing helpers and patterns, by name}

### Data

_(delete when nothing schema-shaped changes)_

```mermaid
erDiagram
    REPORT ||--o{ SHARE_TOKEN : has
```

**Migration:** {expand → backfill → switch. Contract is slice {N}.}
**Reverse:** {the exact down path, tested}

### Earn-it

| Added       | Triggered by                           |
| ----------- | -------------------------------------- |
| {new thing} | {the scenario or risk that demands it} |

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | {expected volume today}                                                       |
| **Breaks first**     | {what fails at 10×, and what you'd do}                                        |
| **Security surface** | {who can call it · what input it trusts · what secrets · what data it stores} |
| **Proof it works**   | {the exact log line or metric that says it's alive in prod}                   |
| **Rollout**          | {flag name, default state, and the rollback path}                             |

### Test plan

| Scenario | Test   | Command         | Point |
| -------- | ------ | --------------- | ----- |
| {name}   | {file} | {exact command} | {the Done when point it serves, or —} |

**E2E:** {the one test that walks the whole slice}

### Chunks

_(how /build splits it — files must be disjoint; write `Single chunk` when it doesn't split)_

| Chunk | Scenarios | Files owned                    |
| ----- | --------- | ------------------------------ |
| A     | 1, 2      | `db/`, `models/share_token.ts` |

Shared files (`types/`, barrel exports, lockfiles) belong to the first part of the build (chunk A) only.

### Risks

| Risk       | Mitigation            |
| ---------- | --------------------- |
| {real one} | {what we do about it} |

### Decisions to record

{Each drafted D-entry in full, as `references/decisions.md` shows it, or
"None — no choice here rejected an option." `/build` appends these to
DECISIONS.md and replaces them with "Recorded as D7, D8."}

## Open items

| ID  | What | Type     | Raised at | Owner | Status | Answer |
| --- | ---- | -------- | --------- | ----- | ------ | ------ |
| O1  | {…}  | question | shape     | user  | Open   | —      |

_Never delete this section or its rows. See references/ledger.md._

## Glossary

_(one entry per term a reader may not know; the spec gate checks the terms on its list)_

- **Backfill** — filling a new column or table from the data already there, before
  the code switches to read it
- **e2e** — end-to-end: one test that walks the whole slice as a user would
- **Lockfile** — the file that pins the exact version of every dependency
