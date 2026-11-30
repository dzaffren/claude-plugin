# The text of the smell list in the reviewer, the verifier and /review, and
# the three seeded repos that the smell-list seeded run reviews. The behaviour
# itself is proved by that run, recorded in docs/specs/smell-list.md.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

zuko=$(dirname "$scripts")
reviewer="$zuko/agents/reviewer.md"
verifier="$zuko/agents/finding-verifier.md"
review="$zuko/skills/review/SKILL.md"
fixture="$here/fixtures/smell-list"

squeezed() { [ -f "$1" ] && tr '\n' ' ' <"$1" | tr -s ' ' || echo "(missing: $1)"; }

# 1. The reviewer looks for five smells and writes a smell block (D203, D204).
reviewer_text=$(cat "$reviewer")
reviewer_flat=$(squeezed "$reviewer")
expect_match '^## Smells$' "$reviewer_text" "reviewer: a Smells part"
expect_match 'It is not a seventh lens' "$reviewer_flat" "reviewer: smells are not a lens"
for smell in 'Long function' 'Long parameter list' 'Copied logic' 'Feature envy' 'Shotgun surgery'; do
  expect_match "\*\*$smell\.\*\*" "$reviewer_flat" "reviewer: the $smell smell"
done
expect_match 'more than twice the median' "$reviewer_flat" "reviewer: long is judged against the file's median (D204)"
expect_match 'Long parameter list\.\*\* .*at least 4 parameters' "$reviewer_flat" "reviewer: a long parameter list takes at least 4 parameters"
expect_match 'at least 4 parameters' "$(squeezed "$verifier")" "verifier: the same floor of 4 parameters"
expect_match 'in 4 or more files \(D204\)' "$reviewer_flat" "reviewer: shotgun surgery starts at 4 files (D204)"
expect_match 'A pattern that one of them allows is not a smell\.' "$reviewer_flat" "reviewer: a CLAUDE.md rule or an active decision wins over a smell"
expect_match '^SMELL: possible \{long function, long parameter list, copied logic, feature envy or shotgun surgery\}$' "$reviewer_text" "reviewer: the SMELL template line"
expect_match '^PLACES: \{' "$reviewer_text" "reviewer: the PLACES field"
expect_match '^WHY: \{one sentence, ending with " · " and one mark\}$' "$reviewer_text" "reviewer: WHY carries one mark"
expect_match '^COVERS: \{' "$reviewer_text" "reviewer: the COVERS field"
expect_match 'never sends `WHY` or `COVERS` to the verifier' "$reviewer_flat" "reviewer: WHY and COVERS stay out of the verifier"
expect_match 'then one smell block per smell' "$reviewer_flat" "reviewer: smell blocks come after the leads"

# 2. The verifier judges a smell by measuring it, and lets a rule win.
verifier_flat=$(squeezed "$verifier")
expect_match '^## A smell$' "$(cat "$verifier")" "verifier: an A smell part"
expect_match 'A claim that starts with `KIND: smell` is a smell\.' "$verifier_flat" "verifier: KIND: smell"
expect_match 'Take the median\.' "$verifier_flat" "verifier: works out the median itself"
expect_match 'more than twice that median' "$verifier_flat" "verifier: the twice-the-median test"
expect_match 'When one exists, REJECT: it is a Quality finding\.' "$verifier_flat" "verifier: copied logic with a helper is Quality"
expect_match 'No CLAUDE\.md file in the repo and no active entry in `DECISIONS\.md` allows the pattern\.' "$verifier_flat" "verifier: a written rule wins"
expect_match 'and on a smell\.' "$verifier_flat" "verifier: no SEVERITY on a smell"
expect_no_match '`WHY`|`COVERS`' "$(cat "$verifier")" "verifier: never told of WHY or COVERS"

# 3. /review verifies smells largest first, stops at five, and never fixes one
# (D203, D205).
review_text=$(cat "$review")
review_flat=$(squeezed "$review")
expect_match 'Never send `WHY` or `COVERS`\.' "$review_flat" "review: WHY and COVERS never reach the verifier"
expect_match 'A smell gets one verifier, also on a large diff \(D203\)\.' "$review_flat" "review: one verifier for each smell (D203)"
expect_match 'When five are confirmed, stop: the rest are not checked \(D205\)\.' "$review_flat" "review: stop at five confirmed (D205)"
expect_match '^Smells     4 raw, 3 confirmed$' "$review_text" "review: the Smells line"
expect_match '^Worth a look   3 smells, not fixed, does not block /ship$' "$review_text" "review: the Worth a look part"
expect_match '`Smells     none in the changed code`' "$review_text" "review: the no-smell form"
expect_match '`2 more not checked`' "$review_flat" "review: the not-checked count"
expect_match 'Never fix a smell\. A smell never blocks `/ship`\.' "$review_flat" "review: a smell is never fixed and never blocks"
expect_match 'the PR body never name a smell \(D203\)' "$review_flat" "review: no smell in the spec or the PR body"

# 4. build.sh makes the planted, ruled and clean repos.
seeded="$work/smell-list"
bash "$fixture/build.sh" "$seeded" >/dev/null 2>&1
expect_exit 0 $? "build.sh makes the three seeded repos"
for repo in planted ruled clean; do
  branch=$(git -C "$seeded/$repo" rev-parse --abbrev-ref HEAD 2>/dev/null)
  expect_match '^feat/exporter-totals$' "$branch" "$repo: on feat/exporter-totals"
done
planted_diff=$(git -C "$seeded/planted" diff main...feat/exporter-totals 2>/dev/null)
expect_match '^\+    "disputed": ' "$planted_diff" "planted: a new status value for shotgun surgery"
expect_match '^\+def gbp_with_vat\(ledger\):' "$planted_diff" "planted: the copied rounding"
expect_match '^\+def refund_line\(payment\):' "$planted_diff" "planted: a feature-envy function"
expect_match '^\+def record_payment\(payment_id, invoice_id, amount, method, reference, received\):' "$planted_diff" "planted: a long parameter list"
copies=$(grep -c '^+def gbp_with_vat(ledger):' <<<"$planted_diff")
expect_match '^2$' "$copies" "planted: the rounding is copied into two exporters"
ruled_diff=$(git -C "$seeded/ruled" diff main...feat/exporter-totals 2>/dev/null)
expect_match 'Each exporter keeps its own formatting code, even when two look alike\.' "$ruled_diff" "ruled: the CLAUDE.md rule"
expect_no_match 'Each exporter keeps its own formatting code' "$planted_diff" "planted: no CLAUDE.md rule"
clean_files=$(git -C "$seeded/clean" diff --name-only main...feat/exporter-totals 2>/dev/null | sort | tr '\n' ' ')
expect_match '^invoice_api/payments\.py tests/test_payments\.py $' "$clean_files" "clean: only the refund_invoice change and its test"
bash "$fixture/build.sh" "$seeded" >/dev/null 2>&1
expect_exit 1 $? "build.sh refuses a folder that already exists"
