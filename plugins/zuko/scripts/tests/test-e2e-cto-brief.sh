# e2e for cto-brief: the real Stop hook, verify-gates.sh, fails a new spec
# with a Goal and no ## Brief, and passes it once the Brief from
# references/brief.md is in. The old rm-forms spec on main gets no line.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

export HOME="$work/e2e-brief-home" XDG_CONFIG_HOME="$work/e2e-brief-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

repo=$(mktemp -d -p "$work")
g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }
git init -q -b main "$repo"
mkdir -p "$repo/docs/specs"
printf '# rm-forms\n\n**Version:** v1 · **Status:** Built · **Type:** Feature · **Project type:** CLI/Library\n\n## Problem\n\nThe forms are slow.\n\n## Open items\n' \
  >"$repo/docs/specs/rm-forms.md"
g add -A
g commit -q -m "chore: start"
g checkout -q -b feat/refund-csv
echo "The forms take four seconds." >>"$repo/docs/specs/rm-forms.md"

payload='{"session_id":"e2e-brief","transcript_path":"/dev/null","cwd":"/","permission_mode":"default","hook_event_name":"Stop","stop_hook_active":false}'
stop() {       # stop: the Stop hook over $repo; sets $hook_out $hook_status
  hook_out=$(CLAUDE_PROJECT_DIR="$repo" bash "$scripts/verify-gates.sh" <<<"$payload" 2>&1)
  hook_status=$?
}

# The Brief from the example in references/brief.md, word for word.
brief=$(awk '/^## The brief at the top of a doc/{f=1} f && /^```markdown$/{c=1;next} c && /^## Goal$/{exit} c' \
  "$(dirname "$scripts")/references/brief.md")
expect_match '^\*\*Next:\*\* `/build refund-csv`$' "$brief" "brief.md: the example Brief ends with its Next part"

write_spec() {   # write_spec yes|no: refund-csv.md, with or without its Brief
  {
    printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
    printf 'Finance exports any month of refunds as a CSV. It ships first, because finance asks for it each month.\n\n'
    [ "$1" = yes ] && printf '%s\n\n' "$brief"
    printf '## Goal\n\n**Locked:** 2026-12-02, by the user after the read-back.\n\n'
    printf 'Finance pulls any month of refunds into a spreadsheet, without asking an engineer.\n\nDone when:\n\n'
    printf '1. **Any month.** Finance picks a month and gets every refund in it.\n'
    printf '2. **Opens in a spreadsheet.** The file opens in Excel and Google Sheets with no fix-up.\n\n'
    printf '## Problem\n\nFinance asks an engineer for each month of refunds.\n\n'
    printf '## Open items\n\n| ID | What | Type | Raised at | Owner | Status | Answer |\n| -- | ---- | ---- | --------- | ----- | ------ | ------ |\n'
  } >"$repo/docs/specs/refund-csv.md"
}

write_spec no
stop
expect_exit 2 "$hook_status" "spec with no Brief: the Stop hook fails the turn"
expect_match '^Spec gate check failed:$' "$hook_out" "spec with no Brief: the gate's list"
expect_match '^- .*docs/specs/refund-csv\.md has no ## Brief at its top\. A new shape or spec opens with it\.$' \
  "$hook_out" "spec with no Brief: names the doc and the missing Brief"
expect_no_match 'rm-forms' "$hook_out" "spec with no Brief: the old rm-forms spec gets no line"

write_spec yes
stop
expect_exit 0 "$hook_status" "spec with the Brief right above its Goal: the gate passes"
expect_match '^$' "$hook_out" "spec with the Brief: the gate prints nothing"
