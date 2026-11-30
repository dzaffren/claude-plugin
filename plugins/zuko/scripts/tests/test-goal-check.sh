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
write_shape() {
  {
    printf '# Refund export\n\n**Project type:** CLI/Library · **Status:** Shaped\n\n'
    printf '## Goal\n\n**Locked:** 2026-12-02, by the user after the read-back.\n\n'
    printf 'Finance pulls any month of refunds into a spreadsheet, without asking an engineer.\n\nDone when:\n\n'
    printf '1. **Any month.** Finance picks a month and gets every refund in it.\n'
    [ -n "${1:-}" ] && printf '   %s\n' "$1"
    printf '2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.\n'
    [ -n "${2:-}" ] && printf '   %s\n' "$2"
    printf '3. **No engineer.** Finance does it alone, with no ticket. You judge this point.\n'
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
