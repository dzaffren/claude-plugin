# The text of the read and guessed marks in the reviewer and /review, and
# that the verifier never gets them (D200). The behaviour itself is proved by
# the seeded run recorded in docs/specs/claim-tags.md.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

zuko=$(dirname "$scripts")
reviewer="$zuko/agents/reviewer.md"
verifier="$zuko/agents/finding-verifier.md"
review="$zuko/skills/review/SKILL.md"

squeezed() { [ -f "$1" ] && tr '\n' ' ' <"$1" | tr -s ' ' || echo "(missing: $1)"; }

# 1. The reviewer writes STEPS, with a mark on every step (scenarios 1 and 2).
reviewer_text=$(cat "$reviewer")
reviewer_flat=$(squeezed "$reviewer")
expect_match '^STEPS: \{the facts the failing case rests on, numbered from 1' "$reviewer_text" "reviewer: the finding template has STEPS"
expect_match '^- `read \{file:line\}`: you opened that line in this review\.$' "$reviewer_text" "reviewer: the read file:line mark"
expect_match '^- `read \{command\}`: you saw the fact in the output of a command that you ran in this review' "$reviewer_text" "reviewer: the read command mark"
expect_match '^- `guessed`: no line or output you saw in this review shows it\.$' "$reviewer_text" "reviewer: the guessed mark"
expect_match 'Every step carries a mark, also when all the steps are read\.' "$reviewer_flat" "reviewer: every step is marked (O3)"
expect_match 'A LEAD has no `STEPS`\.' "$reviewer_flat" "reviewer: a lead has no steps"
expect_match 'sends neither `FAILING CASE` nor `STEPS` to the verifier' "$reviewer_flat" "reviewer: the steps never reach the verifier"

# Each finding example carries STEPS; the LEAD template does not.
examples=$(grep -c '^CLAIM: [^{]' "$reviewer")
steps=$(grep -c '^STEPS:$' "$reviewer")
expect_match "^$examples\$" "$steps" "reviewer: each of the $examples finding examples has a STEPS block"
expect_match ' · guessed$' "$reviewer_text" "reviewer: an example shows a guessed step"
expect_no_match 'read routes/export\.py:14$' "$(awk '/^STEPS:$/,/^```/' "$reviewer")" "reviewer: no step cites the deleted guard's own line as proof it is gone"
expect_match '^  3\. no test calls is_admin with "Admin" · read grep -rn is_admin tests/$' "$reviewer_text" "reviewer: an absence across tests/ is a read command mark"
lead_template=$(awk '/^LEAD: \{/ { f = 1 } f && /^```/ { exit } f' "$reviewer")
expect_no_match '^STEPS' "$lead_template" "reviewer: the LEAD template has no STEPS"

# 2. /review holds the steps back from the verifier and prints them
# (scenarios 4 and 5).
review_flat=$(squeezed "$review")
expect_match 'never the `FAILING CASE`, never the `STEPS`, never the scope block' "$review_flat" "review: the verifier never gets STEPS"
expect_match 'followed by its numbered steps' "$review_flat" "review: the report prints the steps"
expect_match 'Each step is marked read or guessed \(D200\)\.' "$review_flat" "review: each step has its mark"
expect_match 'The Needs validation part, the spec.s `## Review` lines and the PR body never show steps or marks\.' "$review_flat" "review: no marks in leads, the spec or the PR body"
expect_match '^ +1\. .*  +read ' "$(cat "$review")" "review: the layout shows a step with a read mark"
expect_match 'Every finding that the report keeps prints all of its steps, in every category' "$review_flat" "review: every kept finding prints its steps"
expect_match 'also one kept because its verifier cited no defence' "$review_flat" "review: a finding kept with no cited defence prints its steps too"
layout=$(awk '/^## Report and fix/ { f = 1 } f && /^Needs validation/ { exit } f' "$review")
entries=$(grep -cE '^(critical|high|medium|low|scale|coverage) · ' <<<"$layout")
stepped=$(awk '/^(critical|high|medium|low|scale|coverage) · / { e = 1; next } e && /^    1\. / { n++; e = 0 } END { print n + 0 }' <<<"$layout")
expect_match "^$entries\$" "$stepped" "review: each full layout entry shows its steps"

# 3. The verifier knows nothing of steps.
expect_no_match 'STEPS' "$(cat "$verifier")" "verifier: never mentions STEPS"
