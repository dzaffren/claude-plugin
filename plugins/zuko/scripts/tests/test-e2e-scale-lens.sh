# The text of the scale lens in the reviewer, the verifier and /review, and
# the three seeded invoice-api repos that the scale-lens seeded run reviews.
# The behaviour itself is proved by that run, recorded in
# docs/specs/scale-lens.md.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

zuko=$(dirname "$scripts")
reviewer="$zuko/agents/reviewer.md"
verifier="$zuko/agents/finding-verifier.md"
review="$zuko/skills/review/SKILL.md"
fixture="$here/fixtures/scale-lens"

squeezed() { [ -f "$1" ] && tr '\n' ' ' <"$1" | tr -s ' ' || echo "(missing: $1)"; }

# 1. The reviewer runs a sixth lens and writes LOAD, OVERLAP and SCALE.
reviewer_text=$(cat "$reviewer")
reviewer_flat=$(squeezed "$reviewer")
expect_match '^## Six lenses\. Run all six\.$' "$reviewer_text" "reviewer: six lenses"
expect_match '^\*\*Scale\*\*$' "$reviewer_text" "reviewer: a Scale lens"
expect_match '^CATEGORY: \{A0N:2025 name, or correctness, scale, coverage, quality, decisions\}$' "$reviewer_text" "reviewer: scale is a finding category"
expect_match '^LOAD: \{' "$reviewer_text" "reviewer: the finding template has LOAD"
expect_match '^OVERLAP: \{' "$reviewer_text" "reviewer: the finding template has OVERLAP"
expect_match '^SCALE: no Load row, so each pattern is a lead$' "$reviewer_text" "reviewer: no Load row makes a lead (D195)"
expect_match '^SCALE: not checked, the diff adds no loop over data, no check-then-write and no state that grows$' "$reviewer_text" "reviewer: the not-checked SCALE form"
expect_match '^CATEGORY: \{A0N:2025 name, correctness or scale\}$' "$reviewer_text" "reviewer: a lead can be scale"
expect_match 'the expected size of the data, when no Load row says it' "$reviewer_flat" "reviewer: the expected size can be a lead's UNKNOWN"
expect_match 'A scale finding has `CATEGORY: scale` and no `SEVERITY`\.' "$reviewer_flat" "reviewer: scale has no severity"
expect_match 'subprocess' "$reviewer_flat" "reviewer: I/O includes a subprocess (D196)"
expect_match '10 times' "$reviewer_flat" "reviewer: the count at 10 times the load (D196)"
lead_template=$(awk '/^LEAD: \{/ { f = 1 } f && /^```/ { exit } f' "$reviewer")
expect_no_match '^(LOAD|OVERLAP): ' "$lead_template" "reviewer: the LEAD template has no LOAD or OVERLAP"

# 2. The verifier gets LOAD and OVERLAP, and judges a scale claim with the
# spiked rule (scale-lens O6).
verifier_flat=$(squeezed "$verifier")
expect_match '`LOAD` is the spec.s Load row as the finder quoted it' "$verifier_flat" "verifier: LOAD is the quoted Load row"
expect_match 'A third exception to rule 1: a `scale` finding has no single wrong input\.' "$verifier_flat" "verifier: the scale exception"
expect_match 'The `LOAD` row is today.s size, so "later is not now" does not reject a scale finding\.' "$verifier_flat" "verifier: the Load row is today's size"
expect_match 'on a correctness, scale, coverage, quality or decisions finding' "$verifier_flat" "verifier: no SEVERITY on a scale finding"
expect_no_match 'FAILING CASE: ' "$(cat "$verifier")" "verifier: still never shown a FAILING CASE"
expect_no_match 'If a Load row in the repo gives that size' "$verifier_flat" "verifier: another spec's Load row never settles a scale lead (D198)"
expect_match 'Only the spec that `/review` named can give that size' "$verifier_flat" "verifier: only the named spec's Load row counts (D198)"

# 3. /review runs six lenses, names the spec, and prints the Scale line.
review_text=$(cat "$review")
review_flat=$(squeezed "$review")
expect_match '^## The six lenses$' "$review_text" "review: six lenses"
expect_match 'across all six lenses' "$review_text" "review: the size table says six"
expect_match '^\*\*Scale\*\* — ' "$review_text" "review: a Scale block"
expect_match '`SPEC: docs/specs/\{slice\}\.md` for the branch `\{type\}/\{slice\}`' "$review_flat" "review: the reviewer gets the branch's spec (D198)"
expect_match '`SPEC: none`' "$review_flat" "review: SPEC: none when there is no spec"
expect_match 'breaks at the size the spec.s Load row names' "$review_flat" "review: the discipline quote names scale"
expect_match '`LOAD`, `OVERLAP` and `EVIDENCE`' "$review_flat" "review: the verifier gets LOAD and OVERLAP (D199)"
expect_match '^Scale      no Load row, so each pattern is a lead$' "$review_text" "review: the Scale line's lead form"
expect_match 'correctness, scale, coverage, decisions and quality' "$review_flat" "review: scale comes after correctness"
expect_match '^  Overlap: gunicorn runs 4 workers \(OVERVIEW\.md:14\)$' "$review_text" "review: the layout prints a race's Overlap line"
expect_match 'A scale finding prints its `Load:` line, or its `Overlap:` line for a race' "$review_flat" "review: the rule names the Load and Overlap lines"

# 4. build.sh makes the planted, clean and noload repos.
seeded="$work/scale-lens"
bash "$fixture/build.sh" "$seeded" >/dev/null 2>&1
expect_exit 0 $? "build.sh makes the three seeded repos"
for repo in planted clean noload; do
  branch=$(git -C "$seeded/$repo" rev-parse --abbrev-ref HEAD 2>/dev/null)
  expect_match '^feat/ledger-export$' "$branch" "$repo: on feat/ledger-export"
done
planted_diff=$(git -C "$seeded/planted" diff main...feat/ledger-export 2>/dev/null)
expect_match '^\+ +payments = db\.run\("SELECT \* FROM payments WHERE invoice_id = %s"' "$planted_diff" "planted: one payments query for each invoice"
expect_match '^\+ *db\.run\("INSERT INTO refunds' "$planted_diff" "planted: the refund insert after its check"
expect_match '^\+ *_rendered\[invoice_id\] = render_template_string' "$planted_diff" "planted: a dict of rendered invoices that only grows"
expect_match '^\+ *if .*amount <= 0:$' "$planted_diff" "planted: a refund of zero or less gets 400"
clean_diff=$(git -C "$seeded/clean" diff main...feat/ledger-export 2>/dev/null)
expect_match 'isinstance\(amount, bool\)' "$clean_diff" "clean: a JSON true is not an amount"
expect_match '"amount": True' "$clean_diff" "clean: a test posts a JSON true amount"
expect_match 'invoice_id = ANY\(%s\)' "$clean_diff" "clean: one batched payments query"
expect_match '^\+ *UPDATE payments SET refunded = refunded \+ ' "$clean_diff" "clean: the refund is one UPDATE that checks the total"
expect_match '^\+@functools\.lru_cache\(maxsize=1024\)$' "$clean_diff" "clean: a bounded cache"
expect_no_match '_rendered\[' "$clean_diff" "clean: no dict that only grows"
expect_match '^\+ *if .*amount <= 0:$' "$clean_diff" "clean: a refund of zero or less gets 400"
expect_match '^\+ *for currency in \("GBP", "EUR", "USD"\):$' "$clean_diff" "clean: a loop over a fixed list of 3 currencies"
clean_code=$(cat "$seeded"/clean/*/*.py 2>/dev/null)
expect_no_match '\b(requests|urllib|httpx|http\.client|aiohttp)\b' "$clean_code" "clean: no HTTP call"
for test_file in test_export test_refunds test_invoices test_import; do
  expect_match "^\+\+\+ b/tests/$test_file\.py$" "$clean_diff" "clean: tests/$test_file.py changes"
done
changed() { git -C "$seeded/$1" diff --name-only main...feat/ledger-export 2>/dev/null | grep -v '^tests/'; }
expect_match "^$(changed planted | tr '\n' ' ')\$" "$(changed clean | tr '\n' ' ')" "planted and clean change the same files outside tests/"
expect_match '^\| `legacy/import\.py` ' "$(cat "$seeded/clean/docs/specs/ledger-export.md" 2>/dev/null)" "the spec names legacy/import.py"
expect_match '\*\*Load\*\*' "$(cat "$seeded/planted/docs/specs/ledger-export.md" 2>/dev/null)" "planted: the spec has a Load row"
expect_no_match '\*\*Load\*\*' "$(cat "$seeded/noload/docs/specs/ledger-export.md" 2>/dev/null)" "noload: the spec has no Load row"
expect_match 'gunicorn -w 4' "$(cat "$seeded/planted/OVERVIEW.md" 2>/dev/null)" "planted: OVERVIEW.md shows 4 workers"
bash "$fixture/build.sh" "$seeded" >/dev/null 2>&1
expect_exit 1 $? "build.sh refuses a folder that already exists"
