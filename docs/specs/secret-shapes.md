# secret-shapes

**Version:** v1 · **Status:** Refined · **Type:** Bug · **Project type:** CLI/Library

**Shape doc:** docs/specs/strix-findings/shape.md
**Depends on:** None

The secret scan blocks an unquoted `key=value` secret, a live Stripe key, every GitHub token kind, an AWS `ASIA` session key and a password in a connection URL. Today each of these goes into a commit with no prompt (report row N3).

## Brief

_Updated 2026-12-02 by /spec secret-shapes._

**Where we are**

- Spec is Refined: a bug fix in 2 files, written in one stop. Your 4 answers are in.
- 4 scenarios, one area: the patterns in `secret-scan.sh`.
- Slice test passes. I ran the new patterns on 27 sample lines with GNU grep, and each one gave the answer in this spec.

**Your call**

- None. You accepted that the new patterns were not run with macOS grep (O4).

**Next:** `/build secret-shapes`

## Goal

**Locked:** 2026-11-30, by the user after the read-back. Copied from the shape.

zuko's guards stop every command that the v2.8.0 pentest showed slips past them.

Done when:

1. **Each bypass blocked.** Each command in the v2.8.0 report's Findings and Needs validation, except N1, has a test that runs the real hook and gets a block. _This slice serves it, with N3._
2. **Safe commands still pass.** The release step's own commands and the whole suite pass on each slice's branch. _This slice serves it._
3. **Next pentest clean.** The v2.9.0 report and its Strix run list none of these commands again.

## Problem

`secret-scan.sh` reads the lines that a commit adds, and blocks the commit when one matches `pattern` (`secret-scan.sh:165`). The pattern knows 9 key shapes and one `key: "value"` form, and that form needs a quote. On 2026-12-02 I ran each line below through that pattern with `grep -aiE`, the same call the hook makes. Each key is shown in short form, because a whole one would trip the scan on this file:

| Line added | Why it is a secret | Blocked today |
| ---------- | ------------------ | ------------- |
| `password=` and 18 letters and digits | an `.env` or ini file has no quotes | no |
| `API_KEY=` and 32 hex characters | the same | no |
| `secret: ` and 20 letters and digits | a yaml file | no |
| `sk_live_` and 24 letters and digits | a live Stripe key | no |
| `gho_`, `ghs_`, `ghu_` or `ghr_` and 36 characters | a GitHub OAuth, app, user or refresh token | no |
| `ASIA` and 16 capitals and digits | an AWS session key, which `AKIA` does not cover | no |
| `postgres://app:` and a 13-character password and `@db.internal/app` | a database password in the URL | no |
| `password="` and 18 letters and digits and `"` | a quoted value | **yes** |
| `sk-` and 24 characters | an OpenAI-style key | **yes** |

The scan runs before a `git commit` that the agent or the user types, so a key in a config file goes into history, and from there to the remote.

## Slice test

| Check                         | Result |
| ----------------------------- | ------ |
| Cuts every layer it needs     | Yes. One script, `secret-scan.sh`, and its test. |
| One e2e test walks it         | Yes. `test-secret-scan.sh` stages a file in a fixture repo and feeds the real hook a `git commit` payload. |
| Worth shipping alone          | Yes. A key in a `.env` file or a database URL can no longer go into a commit without a prompt. |
| Fits (≤5 scenarios, ≤2 areas) | Yes. 4 scenarios, one area: the secret scan's patterns. |

**Path:** light. A bug fix in 2 files, with no new interface, data or dependency. Pauses 1 and 3 are one stop, and pause 2 is skipped.

## Flow

```mermaid
flowchart LR
    C["git commit"] -- "PreToolUse payload" --> H["secret-scan.sh"]
    H -- "added lines" --> D["diff_text"]
    D -- "lines" --> P["pattern"]
    D -- "lines" --> K["unquoted key=value"]
    D -- "lines" --> U["URL password"]
    D -- "lines" --> A["ASIA key"]
    P -- "no match" --> OK["exit 0: commit runs"]
    K -- "no match" --> OK
    U -- "no match" --> OK
    A -- "no match" --> OK
    P -- "match" --> B["exit 2: Blocked, first 5 lines"]
    K -- "match" --> B
    U -- "match" --> B
    A -- "match" --> B
```

The scan reads the added lines once, and blocks when any of four checks matches.

1. On 2 December, the agent stages `.env` with a line `STRIPE_KEY=` followed by a live Stripe key, and runs `git commit -m "add env"`.
2. `diff_text` returns the added line. `pattern` now holds the `sk_live_` shape, and matches.
3. The hook exits 2 with "Blocked: the changes this commit takes look like they contain secrets", and the commit does not run.

**Like:** a mail room that checks each parcel for a list of known stamps, and opens only the parcels that match.

**Where it stops:** the room only knows the stamps on its list. A secret in a shape that is not on the list still goes out, and the list grows by name.

## Acceptance criteria

```gherkin
Scenario: an unquoted key=value secret blocks
  Given a fixture repo on branch feat/refund-cap, and the file .env staged
  When the staged line is "password=" followed by 18 letters and digits, "API_KEY=" followed by 32 hex characters, "secret: " followed by 20 letters and digits, or "password = " followed by 18 letters and digits
  And the agent runs "git commit -m 'add env'"
  Then the hook exits 2, and the Blocked line shows the added line

Scenario: a line that is code or a reference passes
  Given the same repo
  When the staged line is "password = get_password(user)", "secret = new_secret_value", "password=${DB_PASSWORD}", "secret: {{ vault.dbpass }}", "api_key = config.api_key", "password=short1" or "password="
  Then the hook exits 0

Scenario: a key with a known prefix blocks
  Given the same repo
  When the staged line holds "sk_live_" and 24 letters and digits, "rk_live_" and 24, "gho_", "ghs_", "ghu_" or "ghr_" and 36, or "ASIA" and 16 capitals and digits
  Then the hook exits 2
  And "sk_test_" and 24 letters and digits, "AsiaPacificRegionOffice" and "ASIAPACIFICREGIONCONFIG" each exit 0

Scenario: a password in a connection URL blocks
  Given the same repo
  When the staged line is "DATABASE_URL=postgres://app:" and a 13-character password and "@db.internal:5432/app"
  Then the hook exits 2
  And "postgres://app:${DB_PASSWORD}@db/app", "https://user:pass@example.com/x" and "git clone https://github.com/org/repo.git" each exit 0

Scenario: every form that blocked or passed before still does
  Given test-secret-scan.sh with its current cases
  When the whole suite runs
  Then each blocked form, including "password=" in quotes and an AKIA key, is still blocked, and each clean diff still passes
```

## Scope

**In:**

- The unquoted rule (O1, O3). A value blocks when it is 12 or more of the characters `A-Z a-z 0-9 + / _ = -` right after `password`, `passwd`, `secret`, `api_key` or `access_token`, a `:` or `=`, and optional spaces. It must also hold a digit, and the next character must not be `(`. A value that starts with `$`, `{`, `<`, `%` or `(` is a reference, and passes.
- The prefix list (O2). `sk_live_` and `rk_live_` with 24 or more letters and digits, and `gh` with `p`, `o`, `u`, `s` or `r` and `_` and 36 letters and digits. `ghp_` blocks today, and now its four siblings do too. `sk_test_` still passes.
- The `ASIA` key, with 16 capitals and digits, read as typed, with no capital or digit before or after it. The other patterns ignore case.
- The URL password (O1). `://`, a user, `:`, a password of 8 or more characters that does not start with `$`, `{`, `<`, `%` or `(`, then `@`.
- The block message lists up to 5 lines from all four checks, in line order.

**Out:**

- A quoted reference such as `password="${DB_PASSWORD}"` still blocks, as it does today.
- A secret of letters only, in an unquoted value: it passes (O3). The list grows by name when a pentest finds one.
- A password in a URL that is shorter than 8 characters.
- The `AKIA` key stays as it is. Its case rule is not changed.

## Technical plan

### Approach

`secret-scan.sh` greps `$added` once with `pattern` at `:165`. The plan adds the new prefixes to `pattern`, and adds three more greps after it. Each one adds its hits to `hits`, and the existing `head -5` and the exit 2 stay as they are.

Relies on: the secret scan reads what each commit takes (shipped in secret-scan-scope), and the three entries drafted below (D217, D218, D219).

```mermaid
flowchart TB
    subgraph scan["secret-scan.sh"]
        R["read_commits, diff_text :43-150"] -- "added" --> G1["grep pattern :165"]
        R -- "added" --> G2["grep UNQUOTED (new)"]
        R -- "added" --> G3["grep URL_PASSWORD (new)"]
        R -- "added" --> G4["grep -a ASIA (new, as typed)"]
    end
    G1 -- "hits" --> M["hits, head -5 :167"]
    G2 -- "hits with a digit" --> M
    G3 -- "hits" --> M
    G4 -- "hits" --> M
    M -- "any" --> X["stderr, exit 2"]
```

The new greps share the `-a` flag and the `$added` text with the old one, and each adds lines to one `hits` list.

1. The agent stages `.env` with `DB_PASSWORD=` and 18 letters and digits.
2. `UNQUOTED` matches `DB_PASSWORD=` and the run after it, because `password` is inside `DB_PASSWORD` and the run is 12 or more token characters.
3. A second grep reads the matched value, finds a digit, and keeps the hit. The hook exits 2.

**Like:** a customs officer who looks at a parcel's label first, and opens only the parcels whose label names a risky item.

**Where it stops:** an officer cannot read a label that is not there. A secret with no key name, such as a bare random string, still passes.

### Changes

| File | What changes | Why |
| ---- | ------------ | --- |
| `plugins/zuko/scripts/secret-scan.sh:165` | In `pattern`, `ghp_` becomes `gh[pousr]_`, and `(sk\|rk)_live_[A-Za-z0-9]{24,}` is added. | Scenario 3 |
| `plugins/zuko/scripts/secret-scan.sh:167` | `hits` becomes the first 5 lines of: the `pattern` grep, the `ASIA` grep as typed (`grep -aEn`, with a character before and after), the URL grep, and the unquoted grep with `-o`, filtered by a second grep for a digit in the value. Each part is `grep -an`, so a line number leads each hit. They are sorted by number. | Scenarios 1, 3, 4 |
| `plugins/zuko/scripts/tests/test-secret-scan.sh` | A new section: a helper that stages one line in a fixture repo and scans it, then the block and pass lines of scenarios 1 to 4. Each key is joined from two strings, so this file never holds a whole key. | Scenarios 1 to 5 |

Reusing: the test file's `scan` helper and its fixture repo setup (`:6-25`), and the assembled-key habit at `:17`. No change to `diff_text`, `read_commits` or the message text.

### Earn-it

| Added | Triggered by |
| ----- | ------------ |
| A second grep for a digit | Scenario 2: without it, `password = new_secret_value` in code blocks (O3) |
| A case-sensitive `ASIA` grep | Scenario 3: with `-i`, `AsiaPacificRegionOffice` matches |
| A URL grep | Scenario 4 |

### Non-functionals

|                      |                                                                               |
| -------------------- | ----------------------------------------------------------------------------- |
| **Load**             | 4 greps over the added lines of one commit, a few hundred lines at most. A commit that adds a 5 MB file runs 4 linear passes. No new subprocess beyond grep. |
| **Breaks first**     | A commit with a very large added file: 4 greps instead of 1, still linear. |
| **Security surface** | The hook reads the commit's diff, as today. The Blocked message prints the matched line to stderr, as today, and the `-o` form prints only the match. It stores nothing. |
| **Proof it works**   | "Blocked: the changes this commit takes look like they contain secrets" on stderr, with the added line, for a staged `.env` line `STRIPE_KEY=` and a live key. |
| **Rollout**          | The next zuko release, with no flag, because hooks have no switch. Rollback: revert the commit. |

### Test plan

| Scenario | Test | Command | Point |
| -------- | ---- | ------- | ----- |
| 1. Unquoted key=value | `test-secret-scan.sh`: 4 blocks, with the digit and reference rules | `bash plugins/zuko/scripts/tests/run.sh secret-scan` | 1 |
| 2. Code and references pass | `test-secret-scan.sh`: 7 passes | `bash plugins/zuko/scripts/tests/run.sh secret-scan` | 2 |
| 3. Known prefixes | `test-secret-scan.sh`: 9 blocks, and 3 passes (`sk_test_`, 2 `ASIA` words) | `bash plugins/zuko/scripts/tests/run.sh secret-scan` | 1 |
| 4. URL password | `test-secret-scan.sh`: 1 block and 3 passes | `bash plugins/zuko/scripts/tests/run.sh secret-scan` | 1 |
| 5. Old forms hold | the whole suite | `bash plugins/zuko/scripts/tests/run.sh` | 2 |

**E2E:** `test-secret-scan.sh`. It stages a file in a fixture repo and feeds the real hook a `git commit` payload, as the hook runs in a session.

### Chunks

`Single chunk`. One part of the build owns both files.

### Risks

| Risk | Mitigation |
| ---- | ---------- |
| macOS `grep` reads a new pattern differently from GNU grep (O4). | The patterns use only POSIX classes, `{n,}` and alternation. CI runs Linux and Windows Git Bash, so a Mac run is by hand. |
| A false positive blocks a commit that holds a code line with a digit, such as `token = abc123def456ghi`. | The message says to tell the user what matched, and the user decides. Each pass case in scenario 2 is a test. |
| A real secret of letters only passes the unquoted rule. | Accepted (O3). The list grows by name. |

### Decisions to record

**D217 · 2026-12-02 · The secret scan's unquoted rule blocks a token run of 12 or more characters with a digit, and reads a reference as safe**

Why: v2.8.0 N3. The scan passes `password=` and an 18-character value with no quote, which is how `.env`, ini and yaml files hold a secret. A rule on every 12-character run would block `password = new_secret_value` in code. A digit and a following `(` tell code from a secret (spec O1, O3).
Rejected: a rule on any run with no digit (blocks code that names a variable), a rule only for env and config file names (needs the file name from each diff header, and misses a key in code).
Source: specs/secret-shapes.md
Status: active

**D218 · 2026-12-02 · The secret scan blocks a connection-URL password of 8 or more characters that is not a reference**

Why: v2.8.0 N3. `postgres://app:` and a literal password passes today. A docs placeholder such as `user:pass@host` is shorter than 8 characters, and a reference such as `:${DB_PASSWORD}@` starts with `$`, so each passes (spec O1).
Rejected: any literal password (blocks `user:pass@` in docs), no URL rule (the password goes into history).
Source: specs/secret-shapes.md
Status: active

**D219 · 2026-12-02 · The secret scan adds live Stripe keys and every GitHub token kind, and reads `ASIA` as typed**

Why: v2.8.0 N3. A Stripe test key opens no live account, so `sk_test_` still passes (spec O2). With the scan's `-i` flag, `AsiaPacificRegionOffice` would match `ASIA` and 16 letters, so `ASIA` has its own grep that is case-sensitive and has a boundary.
Rejected: also blocking `sk_test_` (a fixture with a test key then blocks), only the three prefixes in the report (`ghs_`, `ghu_`, `ghr_` and `rk_live_` still pass), `ASIA` in the `-i` pattern (blocks ordinary words).
Source: specs/secret-shapes.md
Status: active

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Which values pass the unquoted `key=value` rule and the URL password rule? | question | spec p1 | user | Resolved | A reference passes: a value that starts with `$`, `{`, `<`, `%` or `(`. In a URL, a literal password of 8 or more characters blocks, and a shorter one passes. 2026-12-02 |
| O2 | Which key prefixes does the scan add? | question | spec p1 | user | Resolved | `sk_live_`, `rk_live_`, `gho_`, `ghs_`, `ghu_`, `ghr_` and `ASIA`. Stripe test keys still pass. 2026-12-02 |
| O3 | How does the unquoted rule tell a code line from a secret? | question | spec p1 | user | Resolved | A run of 12 or more token characters with a digit, not followed by `(`. A secret of letters only passes. 2026-12-02 |
| O4 | I ran the new patterns with GNU grep only. Does macOS grep give the same answers? | unproven | spec p3 | Claude | Accepted risk | The patterns use only POSIX classes, `{n,}` and alternation, and CI covers Linux and Windows. A Mac user reports a wrong block or a missed key. Accepted by the user 2026-12-02. |

_Never delete this section or its rows. See references/ledger.md._

## Glossary

- **Secret scan** — `secret-scan.sh`, a hook that reads the lines a `git commit` adds and blocks the commit when a line looks like a secret.
- **Unquoted `key=value`** — a line such as `API_KEY=abc` with no quote marks around the value, as `.env` and ini files write it.
- **Reference** — a value that names a secret instead of holding it, such as `${DB_PASSWORD}` or `{{ vault.x }}`.
- **Token characters** — the letters, digits and `+ / _ = -` that a key or token is made of.
- **Pentest** — a test that attacks the code on purpose. `/release` runs one on each release.
- **e2e** — end-to-end: one test that walks the whole slice as the hook really runs.
