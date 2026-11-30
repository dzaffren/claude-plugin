# e2e for goal-check: two slices of a scratch idea ship one after the other.
# goal.py points says which point to ask at each ship, the lines that /ship
# writes under each point keep the shape passing the goal check, render puts
# the Scenarios table in the PR body, and the last ship leaves every point met.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

export HOME="$work/e2e-goal-check-home" XDG_CONFIG_HOME="$work/e2e-goal-check-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

repo=$(mktemp -d -p "$work")
g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }
git init -q -b main "$repo"
printf '# Refunds\n' >"$repo/README.md"
g add -A
g commit -q -m "chore: start"
g checkout -q -b feat/refund-csv

specs="$repo/docs/specs"
shape="$specs/refund-export/shape.md"
mkdir -p "$specs/refund-export"

write_shape() {   # write_shape <status> <line under 1> <line under 2> <line under 3>
  cat >"$shape" <<EOF
# Refund export

**Project type:** CLI/Library · **Status:** $1

## Brief

**Where we are**

- refund-csv is next.

**Your call**

- None.

**Next:** \`/ship refund-csv\`

## Goal

**Locked:** 2026-12-02, by the user after the read-back.

Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when:

1. **Any month.** Finance picks a month and gets every refund in it.
   $2
2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.
   $3
3. **No engineer.** Finance does it alone, with no ticket. You judge this point.
   $4

## Problem

Finance asks an engineer for each month of refunds.

## Slices

| # | Slice | Completes | What ships | Why this order |
|---|-------|-----------|------------|----------------|
| 1 | refund-csv | 1, 2 | a CSV of one month | first |
| 2 | vat-columns | 2 | VAT columns | last |

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| -- | ---- | ---- | --------- | ----- | ------ | ------ |
| O1 | Comma or tab? | question | shape | user | Resolved | Comma. 2026-12-02 |
EOF
}

write_spec() {    # write_spec <slice> <status> <test>
  cat >"$specs/$1.md" <<EOF
# $1

**Version:** v1 · **Status:** $2 · **Type:** Feature · **Project type:** CLI/Library

## Technical plan

### Test plan

| Scenario | Test | Command | Point |
| --- | --- | --- | --- |
| 1. Export March | $3.sh | run.sh $3 | 1 |
| 2. A month with no refunds | test-$1.sh | run.sh test-$1 | — |

## Review

2026-12-10 · 2 raw findings, 0 survived. Clean.

## Open items

| ID | What | Type | Raised at | Owner | Status | Answer |
| --- | --- | --- | --- | --- | --- | --- |
EOF
}

points() {        # points [--shipping <slice>]; sets $points_out
  points_out=$(python3 "$scripts/lib/goal.py" points "$shape" "$@" 2>&1)
  expect_exit 0 "$?" "e2e: goal.py points $* exits 0"
}

met1='Met 2026-12-10 by refund-csv: test-e2e-refund-csv exports March and gets all 41 refunds.'
judge='Yours to judge, after the last slice.'

# 1. /ship refund-csv: point 1 is asked, point 2 waits for vat-columns.
write_shape Shaped "" "" ""
write_spec refund-csv Built test-e2e-refund-csv
write_spec vat-columns Refined test-e2e-vat-columns
points --shipping refund-csv
expect_match '^1	Any month	ask	refund-csv$' "$points_out" "e2e ship 1: point 1 is ask"
expect_match '^2	Opens in a spreadsheet	owed	vat-columns$' "$points_out" "e2e ship 1: point 2 is owed by vat-columns"
expect_match '^3	No engineer	judge	vat-columns$' "$points_out" "e2e ship 1: point 3 waits for the last slice"

# The user confirms point 1. /ship writes the lines and ships refund-csv.
write_shape Shaped "$met1" "Owed by vat-columns." "$judge"
write_spec refund-csv Shipped test-e2e-refund-csv
goal_out=$(python3 "$scripts/lib/goal.py" check "$repo" "$shape" 2>&1)
expect_exit 0 "$?" "e2e: goal.py check exits 0 on the shape with its lines"
expect_match '^$' "$goal_out" "e2e: the lines under each point keep the Goal check green"

body="$(g rev-parse --absolute-git-dir)/zuko-pr-body.md"
python3 "$scripts/lib/pr_body.py" render "$specs/refund-csv.md" >"$body"
expect_exit 0 "$?" "e2e: render writes the PR body"
expect_match '## Your call ## Review ## Scenarios' "$(grep '^## ' "$body" | tr '\n' ' ')" "e2e: Scenarios comes after Review"
expect_match '^\| 1\. Export March \| test-e2e-refund-csv\.sh \| pass \| 1 \|$' "$(cat "$body")" "e2e: the scenario row names its test and point"
expect_match '^\| 2\. A month with no refunds \| test-refund-csv\.sh \| pass \| — \|$' "$(cat "$body")" "e2e: a scenario with no point shows —"

# 2. /ship vat-columns: point 2 and the user's own point 3 are asked.
g switch -q -c feat/vat-columns
points --shipping vat-columns
expect_match '^1	Any month	met	refund-csv$' "$points_out" "e2e ship 2: point 1 stays met"
expect_match '^2	Opens in a spreadsheet	ask	refund-csv, vat-columns$' "$points_out" "e2e ship 2: point 2 is ask"
expect_match '^3	No engineer	ask	$' "$points_out" "e2e ship 2: point 3 is ask, with no slice left"

# The user confirms both. Every point is met, and the shape is Done.
write_shape Done "$met1" "Met 2026-12-20 by vat-columns: test-e2e-vat-columns opens the file in Excel and Google Sheets." \
  "Met 2026-12-20 by vat-columns: Aisha exported November alone, with no ticket."
write_spec vat-columns Shipped test-e2e-vat-columns
points
expect_exit 3 "$(grep -c '	met	' <<<"$points_out")" "e2e: every point is met"
expect_exit 0 "$(grep -vc '	met	' <<<"$points_out")" "e2e: no point is left"
gate_out=$(echo '{}' | CLAUDE_PROJECT_DIR="$repo" bash "$scripts/check-open-items.sh" 2>&1)
expect_exit 0 "$?" "e2e: the Done shape with no Open row passes the gate"
