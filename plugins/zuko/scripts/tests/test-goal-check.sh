# goal-check: /ship asks the user to tick each Done when point, and /status
# counts the ticks. goal.py points works out each point's state from the
# shape and the slice specs, so the rules are tested in the script. The stage
# text is prompt text, so the rest checks the text.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

zuko=$(dirname "$scripts")
ship_md="$zuko/skills/ship/SKILL.md"

squeezed() { [ -f "$1" ] && tr '\n' ' ' <"$1" | tr -s ' ' || echo "(missing: $1)"; }
section() { [ -f "$1" ] && awk -v h="## $2" '$0==h{f=1;next} /^## /{f=0} f' "$1" | tr '\n' ' ' | tr -s ' ' || echo "(missing: $1)"; }

specs="$work/goal-check/docs/specs"
shape="$specs/refund-export/shape.md"
mkdir -p "$specs/refund-export"

# write_shape [lines under point 1] [lines under point 2] [lines under point 3]
# Point 3 says "You judge this point" unless judge is set to "".
write_shape() {
  {
    printf '# Refund export\n\n**Project type:** CLI/Library · **Status:** Shaped\n\n'
    printf '## Goal\n\n**Locked:** 2026-12-02, by the user after the read-back.\n\n'
    printf 'Finance pulls any month of refunds into a spreadsheet, without asking an engineer.\n\nDone when:\n\n'
    printf '1. **Any month.** Finance picks a month and gets every refund in it.\n'
    [ -n "${1:-}" ] && printf '   %s\n' "$1"
    printf '2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.\n'
    [ -n "${2:-}" ] && printf '   %s\n' "$2"
    printf '3. **No engineer.** Finance does it alone, with no ticket.%s\n' "${judge- You judge this point.}"
    [ -n "${3:-}" ] && printf '   %s\n' "$3"
    printf '\n## Slices\n\n| # | Slice | Completes | What ships | Why this order |\n|---|-------|-----------|------------|----------------|\n'
    printf '| 1 | refund-csv | 1, 2 | a CSV | first |\n| 2 | vat-columns | 2 | VAT | last |\n'
    printf '\n## Open items\n'
  } >"$shape"
}

write_spec() {     # write_spec <slice> <status>
  printf '# %s\n\n**Version:** v1 · **Status:** %s · **Type:** Feature\n\n## Open items\n' "$1" "$2" >"$specs/$1.md"
}

points() {         # points [--shipping <slice>]; sets $points_out $points_status
  points_out=$(python3 "$scripts/lib/goal.py" points "$shape" "$@" 2>&1)
  points_status=$?
}

met1='Met 2026-12-10 by refund-csv: test-e2e-refund-csv exports March and gets all 41 refunds.'

# --- Scenario 1: /ship proposes a tick with its proof, and the user confirms it ---
write_shape; write_spec refund-csv Built; write_spec vat-columns Refined
points --shipping refund-csv
expect_exit 0 "$points_status" "points: exits 0"
expect_match '^1	Any month	ask	refund-csv$' "$points_out" "shipping refund-csv: point 1 is ask"
write_shape "$met1"; write_spec refund-csv Shipped
points
expect_match '^1	Any month	met	refund-csv$' "$points_out" "a Met line: point 1 is met, by the slice it names"
ship_refresh=$(section "$ship_md" "Refresh the overview")
expect_match 'python3 "\$\{CLAUDE_PLUGIN_ROOT\}/scripts/lib/goal\.py" points docs/specs/\{idea\}/shape\.md --shipping \{slice\}' \
  "$ship_refresh" "ship refresh: runs goal.py points with --shipping"
expect_match 'Proof: ' "$ship_refresh" "ship refresh: each tick names its proof"
expect_match '"Yes, met \(Recommended\)" and "No, not met"' "$ship_refresh" "ship refresh: the tick's two answers"
expect_match '`Met \{date\} by \{slice\}: \{proof\}\.`' "$ship_refresh" "ship refresh: the Met line format"

# --- Scenario 2: a point that two slices complete stays owed until both ship ---
write_shape; write_spec refund-csv Built; write_spec vat-columns Refined
points --shipping refund-csv
expect_match '^2	Opens in a spreadsheet	owed	vat-columns$' "$points_out" "shipping refund-csv: point 2 is owed by vat-columns"
write_shape "$met1" "Owed by vat-columns."; write_spec refund-csv Shipped
points --shipping vat-columns
expect_match '^2	Opens in a spreadsheet	ask	refund-csv, vat-columns$' "$points_out" "shipping vat-columns: point 2 is ask"
write_spec vat-columns Shipped
points
expect_match '^2	Opens in a spreadsheet	ask	' "$points_out" "both Shipped, no Met line: point 2 is ask"
rm "$specs/vat-columns.md"
points
expect_match '^2	Opens in a spreadsheet	owed	vat-columns$' "$points_out" "a slice with no spec: owed by the name it could not find"
expect_match '`Owed by \{slice\}, \{slice\}\.`' "$(section "$ship_md" "Refresh the overview")" "ship refresh: the Owed line format"

# --- Scenario 3: the user says a point is not met ---
notmet='Owed by vat-columns. Not met at refund-csv on 2026-12-10: a March file with 3 refunds is missing.'
write_shape "$notmet" "Owed by vat-columns."; write_spec refund-csv Shipped; write_spec vat-columns Refined
points
expect_match '^1	Any month	owed	vat-columns$' "$points_out" "a no: point 1 stays owed by the slice the user named"
points --shipping vat-columns
expect_match '^1	Any month	ask	refund-csv, vat-columns$' "$points_out" "the named slice ships: point 1 is ask again"
ship_refresh=$(section "$ship_md" "Refresh the overview")
expect_match '"Which slice owes point 1 now\?"' "$ship_refresh" "ship refresh: a no asks which slice owes the point"
expect_match '"A new slice, through /shape continue"' "$ship_refresh" "ship refresh: a new slice is one answer"
expect_match 'A no does not stop the push\.' "$ship_refresh" "ship refresh: the push still goes ahead"
expect_match '`Owed by \{slice\}\. Not met at \{slice\} on \{date\}: \{the user.s reason\}\.`' "$ship_refresh" \
  "ship refresh: the not-met line format"

# --- Scenario 4: the PR body shows each scenario with its test ---
# write_body_spec <name> <Test plan header> <rows...>: a spec that render passes
write_body_spec() {
  local name=$1 header=$2 row
  shift 2
  {
    printf '# %s\n\n**Version:** v1 · **Status:** Built · **Type:** Feature\n\n## Technical plan\n\n### Test plan\n\n' "$name"
    printf '%s\n' "$header"
    for row in "$@"; do printf '%s\n' "$row"; done
    printf '\n**E2E:** `test-e2e-refund-csv.sh`.\n\n## Review\n\n2026-12-10 · 3 raw findings, 0 survived. Clean.\n\n'
    printf '## Open items\n\n| ID | What | Type | Raised at | Owner | Status | Answer |\n| --- | --- | --- | --- | --- | --- | --- |\n\n## Glossary\n'
  } >"$specs/$name.md"
}
render() {         # render <name> [--red <test>]...; sets $render_out $render_status
  local name=$1
  shift
  render_out=$(python3 "$scripts/lib/pr_body.py" render "$specs/$name.md" "$@" 2>&1)
  render_status=$?
}

write_body_spec refund-csv '| Scenario | Test | Command | Point |
| --- | --- | --- | --- |' \
  '| 1. Export November | test-e2e-refund-csv.sh | run.sh test-e2e-refund-csv | 1 |' \
  '| 2. A month with no refunds | test-refund-csv.sh | run.sh test-refund-csv | — |' \
  '| 3. Finance reads the file | by hand, at the next real export | — | 3 |'
render refund-csv
expect_exit 0 "$render_status" "render: a spec with a Point column renders"
expect_match '## Your call ## Review ## Scenarios$' "$(grep '^## ' <<<"$render_out" | tr '\n' ' ' | sed 's/ $//')" \
  "render: ## Scenarios comes last, after ## Review"
expect_match '^\| Scenario \| Test \| Result \| Point \|$' "$render_out" "render: the table header"
expect_match '^\| 1\. Export November \| test-e2e-refund-csv\.sh \| pass \| 1 \|$' "$render_out" "render: a scenario with its test, pass and its point"
expect_match '^\| 2\. A month with no refunds \| test-refund-csv\.sh \| pass \| — \|$' "$render_out" "render: a scenario that serves no point shows —"
expect_match '^\| 3\. Finance reads the file \| by hand, at the next real export \| by hand \| 3 \|$' "$render_out" \
  "render: a row with no command shows by hand, not pass"

render refund-csv --red test-refund-csv
expect_match '^\| 2\. A month with no refunds \| test-refund-csv\.sh \| fail, as on the base branch \| — \|$' "$render_out" \
  "render --red: the red test shows fail, as on the base branch"
expect_match '^\| 1\. Export November \| test-e2e-refund-csv\.sh \| pass \| 1 \|$' "$render_out" \
  "render --red: test-refund-csv does not match test-e2e-refund-csv"

write_body_spec old-csv '| Scenario | Test | Command |
| --- | --- | --- |' '| 1. Export November | test-e2e-refund-csv.sh | run.sh test-e2e-refund-csv |'
render old-csv
expect_match '^\| 1\. Export November \| test-e2e-refund-csv\.sh \| pass \| — \|$' "$render_out" "render: an old spec with no Point column shows —"

python3 "$scripts/lib/pr_body.py" render "$specs/refund-csv.md" --red >/dev/null 2>&1
expect_exit 2 "$?" "render: --red with no test is bad usage"

pr=$(section "$ship_md" "The PR")
expect_no_match 'Do not list the scenarios' "$pr" "ship pr: the old no-scenario rule is gone"
expect_match '1\. \*\*Your call\*\*, \*\*Review\*\* and \*\*Scenarios\*\*, as `render` prints them\. Do not edit them\.' "$pr" \
  "ship pr: Scenarios comes with Your call and Review"
expect_match '--red \{test\}' "$pr" "ship pr: a red test from a Decided alone row goes to render as --red"
expect_match "sed -n '/\\^## Review\\\$/,\\\$p' \\{git-dir\\}/zuko-pr-body\\.md \\| grep -v '\\^\\|' \\| wc -w" "$pr" \
  "ship pr: the word count leaves out the table rows"
expect_match '\| Scenario \| Test \| Command \| Point \|' "$(squeezed "$zuko/skills/spec/references/spec-template.md")" \
  "spec template: the Test plan has a Point column"

# --- Scenario 5: the last slice ships, and the idea is done ---
judge_line='Yours to judge, after the last slice.'
write_shape "$met1" "Owed by vat-columns." "$judge_line"; write_spec refund-csv Shipped; write_spec vat-columns Refined
points
expect_match '^3	No engineer	judge	vat-columns$' "$points_out" "a point the user judges: judge while a slice is left"
points --shipping vat-columns
expect_match '^3	No engineer	ask	$' "$points_out" "the last slice ships: the judge point is ask"
write_shape "$met1" "Met 2026-12-20 by vat-columns: test-e2e-vat-columns opens the file in Excel." \
  "Met 2026-12-20 by vat-columns: Aisha exported November alone."
points
expect_exit 3 "$(grep -c '	met	' <<<"$points_out")" "every point has a Met line: 3 of 3 met"
judge="" write_shape
points --shipping refund-csv
expect_match '^3	No engineer	owed	vat-columns$' "$points_out" "a point that no slice lists: owed by every slice left"
printf '# Old idea\n\n**Status:** Shaped\n\n## Problem\n\nOld.\n\n## Open items\n' >"$shape"
points
expect_exit 0 "$points_status" "an old shape with no Goal: exits 0"
expect_match '^note	Goal: none, older shape\.$' "$points_out" "an old shape with no Goal: one note"

write_shape "$met1" "Owed by vat-columns." "$judge_line"
goal_check=$(python3 -c 'import sys; sys.path.insert(0, sys.argv[1]); import goal
print(goal.goal_findings(goal.pr_body.sections(open(sys.argv[2], encoding="utf-8").read())["Goal"]))' "$scripts/lib" "$shape")
expect_match '^\(\[\], \{1, 2, 3\}\)$' "$goal_check" "the Goal check skips the lines under each point"

done_repo=$(mktemp -d -p "$work")
mkdir -p "$done_repo/docs/specs/refund-export"
printf '# Refund export\n\n**Status:** Done\n\n## Open items\n\n| ID | What | Type | Raised at | Owner | Status | Answer |\n| -- | -- | -- | -- | -- | -- | -- |\n| O4 | Who can refund? | question | shape | user | Open | — |\n' \
  >"$done_repo/docs/specs/refund-export/shape.md"
gate_out=$(echo '{}' | CLAUDE_PROJECT_DIR="$done_repo" bash "$scripts/check-open-items.sh" 2>&1)
expect_exit 2 "$?" "a Done shape with an Open row fails the gate"
expect_match 'refund-export/shape\.md is .Done.' "$gate_out" "the gate names the Done shape"

ship_refresh=$(section "$ship_md" "Refresh the overview")
expect_match '`judge` .* Write the judge line\.' "$ship_refresh" "ship refresh: a judge point waits for the last slice"
expect_match '`Yours to judge, after the last slice\.`' "$ship_refresh" "ship refresh: the judge line format"
expect_match 'set the shape.s Status line to `\*\*Status:\*\* Done`' "$ship_refresh" "ship refresh: every point met sets the shape to Done"
expect_match '`\{idea\} is done: all \{n\} points are met\.`' "$(section "$ship_md" "Close out")" "ship close out: says the idea is done"
status_md=$(squeezed "$zuko/skills/status/SKILL.md")
expect_match 'python3 "\$\{CLAUDE_PLUGIN_ROOT\}/scripts/lib/goal\.py" points docs/specs/\{idea\}/shape\.md' "$status_md" "status: runs goal.py points"
expect_match 'goal: 1 of 3 points met' "$status_md" "status: the goal count line"
expect_match 'goal: 3 of 3 points met, done' "$status_md" "status: a done idea"
expect_match 'goal: none, older shape' "$status_md" "status: an old shape"
