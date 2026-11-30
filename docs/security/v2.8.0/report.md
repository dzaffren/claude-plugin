# Pentest v2.8.0

**Result:** pass
**Mode:** code-level
**Range:** v2.7.0..6643641 (12 commits)
**Date:** 2026-11-30

## Findings

| ID | Severity | Category | Where | Description |
| -- | -------- | -------- | ----- | ----------- |
| P1 | low | A06:2025 Insecure Design | plugins/zuko/scripts/lib/git-command.py:1091 protected_path | protected_path treats a home dir as protected only for the exact forms `$HOME` and `${HOME}`, so `rm -rf ${HOME:-x}` passes the rm guard |
| P2 | low | A06:2025 Insecure Design | plugins/zuko/scripts/lib/git-command.py:1099 protected_path | protected_path judges a glob only as the first character of the last path part, so a glob in a middle part or a brace in the last part passes the rm guard |
| S1 | low | A06:2025 Insecure Design (CWE-693) | plugins/zuko/scripts/block-pentest-target.sh:165 program_of | Pentest one-host guard skipped when curl/wget follows a wrapper option or sits inside a compound statement |
| S2 | medium | A06:2025 Insecure Design (CWE-1286) | plugins/zuko/scripts/block-pentest-target.sh:99 host_port | Pentest one-host guard reads the host after a `#@` fragment instead of the host curl connects to |
| S3 | medium | A06:2025 Insecure Design (CWE-693) | plugins/zuko/scripts/block-pentest-target.sh:201 check_net | Pentest one-host guard misses extra bare hosts, followed redirects, proxy environment variables and curl config files |
| S4 | low | A06:2025 Insecure Design (CWE-693) | plugins/zuko/scripts/block-pentest-target.sh:122 module level (NET) | Pentest one-host guard only recognises seven network tools; python stdin scripts, /dev/tcp, git, ssh, telnet, socat and others pass unchecked |
| S5 | medium | A06:2025 Insecure Design (CWE-184) | plugins/zuko/scripts/lib/git-command.py:1091 protected_path | Recursive-rm guard misses brace expansion and ${HOME:?}/${HOME%/} forms of / and home |

## Needs validation

| ID | Category | Where | Description | Unknown |
| -- | -------- | ----- | ----------- | ------- |
| N1 | A06:2025 Insecure Design (CWE-1333) | plugins/zuko/scripts/lib/words.py:67 module level (INLINE_CODE) | Strix: Cubic-time inline-code regex in the word, glossary and PR-body checks lets a spec stall the save and Stop hooks | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N2 | A05:2025 Injection (CWE-78) | plugins/zuko/scripts/scope-pentester-bash.sh:291 module level (TAR_ENV) | Strix: Pentester fence allows environment-variable prefixes that make an allowed command run arbitrary programs (e.g. GIT_EXTERNAL_DIFF with read-only git) | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N3 | A06:2025 Insecure Design (CWE-693) | plugins/zuko/scripts/secret-scan.sh:165 module level (the key pattern) | Strix: Pre-commit secret scan misses unquoted key=value secrets, Stripe, GitHub OAuth and AWS session keys, and credentials in connection URLs | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N4 | A06:2025 Insecure Design (CWE-184) | plugins/zuko/scripts/lib/git-command.py:829 tokenise | Strix: Command guard misreads ANSI-C ($'...') and locale ($"...") quoting, allowing force push, commits on main and recursive rm | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N5 | A01:2025 Broken Access Control (CWE-73) | plugins/zuko/scripts/scope-pentester-bash.sh:430 check_command | Strix: Pentester fence does not path-check or restrict git inside the scratch copy (writes outside scratch, program execution via config/difftool) | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N6 | A10:2025 Mishandling of Exceptional Conditions (CWE-754) | plugins/zuko/scripts/lib/pr_body.py:154 decided | Strix: Ship gate silently drops Decided alone rows with an unescaped pipe or a case variant in the Status cell | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N7 | A06:2025 Insecure Design (CWE-693) | plugins/zuko/scripts/lib/git-command.py:643 shell_strings | Strix: Command guard ignores commands fed to a shell through heredoc, here-string or pipe | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |
| N8 | A05:2025 Injection (CWE-88) | plugins/zuko/scripts/scope-pentester-bash.sh:359 check_interpreter | Strix: Pentester fence interpreter check is bypassed by option smuggling (python3 e.py -m tracked, -W tracked e.py, node --require=) | whether Strix's proof reaches this line: zuko's verifier could not trace it in the code |

## Assessed

- A02:2025 Security Misconfiguration — hooks.json (2 hooks added), frontmatter of release/SKILL.md and ship/SKILL.md: no tools or allowed-tools change
- A03:2025 Software Supply Chain Failures — no lockfile, manifest or plugin.json change in the range
- A05:2025 Injection — subprocess calls in words.py, goal.py, git-command.py (read_config, native_path), check-words.sh, load-ste-words.sh, verify-gates.sh; regex built from --red in pr_body.py
- A06:2025 Insecure Design — the guard parser and the guards that it feeds: block-dangerous.sh, git-command.py, secret-scan.sh, block-attribution.sh
- A10:2025 Mishandling of Exceptional Conditions — the error paths of words.py, goal.py and check-words.sh (they fail closed with exit 2)
- Secrets — added lines with key shapes: none
- ATTACK-CLASSES (Cloudflare c1c8a8c) — Injection, Resource and file handling, Business logic, Obvious things: block-dangerous.sh, git-command.py, secret-scan.sh, block-attribution.sh, words.py, goal.py, pr_body.py, fence.py, check-words.sh, load-ste-words.sh, verify-gates.sh, check-open-items.sh, hooks.json, auto-format.sh
- AI-AND-LLM (Cloudflare c1c8a8c) — excessive agency, action binding (guards that hold an agent's Bash calls): block-dangerous.sh, secret-scan.sh, block-attribution.sh, ship/SKILL.md goal ticks
- SUPPLY-CHAIN-AND-RELEASE (Cloudflare c1c8a8c) — plugin and extension trust expansion, release authorization: hooks.json, release/SKILL.md, auto-format.sh
- STRIX 1.7.0 (standard, anthropic/claude-sonnet-5-5) — 18 found, 5 confirmed, 8 needs validation, 5 outside · $9.20 of $10 · incomplete

## Not assessed

- A01:2025 Broken Access Control — needs a running server
- A04:2025 Cryptographic Failures — the range adds no hashing, signing, token or TLS code
- A07:2025 Authentication Failures — needs a running server
- A08:2025 Software or Data Integrity Failures — the range changes no CI workflow, update or deserialisation path
- A09:2025 Security Logging and Alerting Failures — the range adds no auth or security event logging
- A06:2025 Insecure Design (pentester fence) — scope-pentester-bash.sh was not attacked, because it fences this agent (same as v2.7.0)
- A06:2025 Insecure Design (pentest target guard) — block-pentest-target.sh: the pentester's proof was cut off by its turn limit
- CLIENT-SIDE (Cloudflare c1c8a8c) — the range has no browser code. The old design-taste-frontend assets were not reached
- CLOUD-AND-DEPLOYMENT (Cloudflare c1c8a8c) — no IAM, container or deployment config in the range
- DATA-ISOLATION-AND-LIFECYCLE (Cloudflare c1c8a8c) — no shared store, export or retention code in the range
- DESKTOP-MOBILE-AND-LOCAL-IPC (Cloudflare c1c8a8c) — no native app, deep link or local IPC in the range
- MEMORY-SAFETY-AND-BINARY (Cloudflare c1c8a8c) — no native code in the range
- PROTOCOLS-RPC-AND-MESSAGING (Cloudflare c1c8a8c) — no RPC, queue or webhook code in the range
- WEB-PROTOCOL-AND-AUTH (Cloudflare c1c8a8c) — no HTTP server, session or token code in the range

## Files checked

- plugins/zuko/hooks/hooks.json
- plugins/zuko/scripts/block-dangerous.sh
- plugins/zuko/scripts/lib/git-command.py
- plugins/zuko/scripts/secret-scan.sh
- plugins/zuko/scripts/block-attribution.sh
- plugins/zuko/scripts/check-words.sh
- plugins/zuko/scripts/load-ste-words.sh
- plugins/zuko/scripts/lib/words.py
- plugins/zuko/scripts/lib/goal.py
- plugins/zuko/scripts/lib/fence.py
- plugins/zuko/scripts/lib/pr_body.py
- plugins/zuko/scripts/verify-gates.sh
- plugins/zuko/scripts/check-open-items.sh
- plugins/zuko/skills/release/SKILL.md
- plugins/zuko/skills/ship/SKILL.md
- plugins/zuko/scripts/auto-format.sh
