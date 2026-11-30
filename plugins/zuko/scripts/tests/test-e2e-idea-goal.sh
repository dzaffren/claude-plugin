# e2e for idea-goal: the real Stop hook, verify-gates.sh, fails a new shape
# with no ## Goal, passes it once the Goal and the Completes column are in,
# and passes a spec that copies the goal. An old shape on main, changed on the
# branch, gets no line.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

export HOME="$work/e2e-goal-home" XDG_CONFIG_HOME="$work/e2e-goal-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

repo=$(mktemp -d -p "$work")
g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }
git init -q -b main "$repo"
mkdir -p "$repo/docs/specs/guard-leads" "$repo/docs/specs/refund-export"
printf '# Guard leads\n\n**Project type:** CLI/Library · **Status:** Shaped\n\n## Problem\n\nThe guards miss leads.\n\n## Open items\n' \
  >"$repo/docs/specs/guard-leads/shape.md"
g add -A
g commit -q -m "chore: start"
g checkout -q -b feat/refund-export
echo "The guards miss two leads a week." >>"$repo/docs/specs/guard-leads/shape.md"

payload='{"session_id":"e2e-goal","transcript_path":"/dev/null","cwd":"/","permission_mode":"default","hook_event_name":"Stop","stop_hook_active":false}'
stop() {       # stop: the Stop hook over $repo; sets $hook_out $hook_status
  hook_out=$(CLAUDE_PROJECT_DIR="$repo" bash "$scripts/verify-gates.sh" <<<"$payload" 2>&1)
  hook_status=$?
}

goal='**Locked:** 2026-12-02, by the user after the read-back.

Finance pulls any month of refunds into a spreadsheet, without asking an engineer.

Done when:

1. **Any month.** Finance picks a month and gets every refund in it.
2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.
3. **No engineer.** Finance does it alone, with no ticket.'

brief='## Brief\n\n**Where we are**\n\n- The shape is written.\n\n**Your call**\n\n- None.\n\n**Next:** `/spec refund-csv`\n\n'

write_shape() {   # write_shape yes|no: the refund-export shape, with or without its Goal
  {
    printf '# Refund export\n\n**Project type:** CLI/Library · **Status:** Shaped\n\n'
    printf "$brief"
    [ "$1" = yes ] && printf '## Goal\n\n%s\n\n' "$goal"
    printf '## Problem\n\nFinance asks an engineer for each month of refunds, and waits two days.\n\n## Slices\n\n'
    printf '| # | Slice | Completes | What ships | Why this order |\n|---|-------|-----------|------------|----------------|\n'
    printf '| 1 | refund-csv | 1, 2 | a CSV of one month | the smallest useful part |\n'
    printf '| 2 | finance-button | 3 | a button for finance | needs the CSV |\n'
    printf '| 3 | vat-columns | none | VAT in the CSV | nice to have |\n\n'
    printf '## Open items\n\n| ID | What | Type | Raised at | Owner | Status | Answer |\n| -- | ---- | ---- | --------- | ----- | ------ | ------ |\n'
  } >"$repo/docs/specs/refund-export/shape.md"
}

write_shape no
stop
expect_exit 2 "$hook_status" "shape with no Goal: the Stop hook fails the turn"
expect_match '^Spec gate check failed:$' "$hook_out" "shape with no Goal: the gate's list"
expect_match '^- .*docs/specs/refund-export/shape\.md has no ## Goal section\. A new shape or spec states its goal\.$' \
  "$hook_out" "shape with no Goal: names the doc and the missing section"
expect_no_match 'guard-leads' "$hook_out" "shape with no Goal: the old guard-leads shape gets no line"

write_shape yes
stop
expect_exit 0 "$hook_status" "shape with its Goal and Completes 1, 2 / 3 / none: the gate passes"
expect_no_match 'Goal' "$hook_out" "shape with its Goal: no goal line"

{
  printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
  printf '**Shape doc:** docs/specs/refund-export/shape.md\n\n'
  printf "$brief"
  printf '## Goal\n\n'
  printf '%s\n\n' "$goal" | sed -e 's/read-back\./read-back. Copied from the shape./' \
    -e 's/^\(1\..*\)$/\1 _This slice completes it._/' -e 's/^\(2\..*\)$/\1 _This slice completes it._/'
  printf '## Problem\n\nFinance asks an engineer for each month of refunds.\n\n'
  printf '## Open items\n\n| ID | What | Type | Raised at | Owner | Status | Answer |\n| -- | ---- | ---- | --------- | ----- | ------ | ------ |\n'
} >"$repo/docs/specs/refund-csv.md"
expect_match '^1\. \*\*Any month\.\*\* .* _This slice completes it\._$' "$(cat "$repo/docs/specs/refund-csv.md")" \
  "spec: point 1 is marked for this slice"
stop
expect_exit 0 "$hook_status" "spec that copies the goal: the gate passes"
expect_match '^$' "$hook_out" "spec that copies the goal: the gate prints nothing"
