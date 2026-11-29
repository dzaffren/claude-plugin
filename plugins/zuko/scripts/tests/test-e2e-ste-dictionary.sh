# e2e for ste-dictionary: with a words file in the home folder, the after-save
# hook, as hooks.json wires it, flags a word that STE does not approve, lets a
# kept software word through, and goes quiet once the line is fixed. The
# session start hook names the file. It reads the real references/voice.md.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

# Python on Windows finds the home through USERPROFILE, so set both.
export HOME="$work/e2e-ste-home" USERPROFILE="$work/e2e-ste-home" XDG_CONFIG_HOME="$work/e2e-ste-home/.config" GIT_CONFIG_NOSYSTEM=1
ste="$HOME/.config/zuko/ste-words.tsv"
mkdir -p "$(dirname "$ste")"
printf '# Private copy, never commit it.\ncommence\tstart\ncommit\tsend\nprior to\tbefore\n' >"$ste"

repo=$(mktemp -d -p "$work")
g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }
git init -q -b main "$repo"
mkdir -p "$repo/docs/specs"
echo "# Raslaw" >"$repo/README.md"
g add -A
g commit -q -m "chore: start"
g checkout -q -b feat/refund-export

doc="$repo/docs/specs/refund-export.md"
{
  printf '# refund-export\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n## Problem\n\n'
  for n in $(seq 7 11); do echo "Finance exports 40 refunds a week by hand, row $n."; done
  echo "The export will commence at 02:00."
  echo "Commit the fix to the branch."
  printf '\n## Open items\n\n| ID | What | Type | Raised at | Owner | Status | Answer |\n| -- | ---- | ---- | --------- | ----- | ------ | ------ |\n'
} >"$doc"

# The commands exactly as hooks.json runs them, with the plugin root set.
hook() {       # hook <event> <script>: the command that hooks.json runs for <script>
  python3 -c '
import json, sys
for group in json.load(open(sys.argv[1]))["hooks"][sys.argv[2]]:
    for h in group["hooks"]:
        if sys.argv[3] in h["command"]:
            print(h["command"])' "$scripts/../hooks/hooks.json" "$1" "$2"
}
save_cmd=$(hook PostToolUse check-words.sh)
start_cmd=$(hook SessionStart load-ste-words.sh)
expect_match 'load-ste-words\.sh' "$start_cmd" "hooks.json: SessionStart runs load-ste-words.sh"

run() {        # run <command> [stdin]: sets $hook_out $hook_status
  hook_out=$(cd "$repo" && CLAUDE_PROJECT_DIR="$repo" CLAUDE_PLUGIN_ROOT="$(dirname "$scripts")" bash -c "$1" <<<"${2:-}" 2>&1)
  hook_status=$?
}
save() {       # save: the PostToolUse call for an Edit of $doc
  run "$save_cmd" "$(python3 -c 'import json, sys; print(json.dumps({"hook_event_name": "PostToolUse", "tool_name": "Edit",
    "tool_input": {"file_path": sys.argv[1], "old_string": "x", "new_string": "y"}}))' "$(native "$doc")")"
}

run "$start_cmd"
expect_exit 0 "$hook_status" "session start: exits 0"
expect_match '^STE words file: 3 words from ~/\.config/zuko/ste-words\.tsv, 9 kept\.$' "$hook_out" \
  "session start: names the file and its counts"

save
expect_exit 2 "$hook_status" "not STE: the hook exits 2, so Claude reads the message"
expect_match '^Word check: docs/specs/refund-export\.md$' "$hook_out" "not STE: names the doc"
expect_match '^- line 12: "commence" is not an STE word\. Write "start"\.$' "$hook_out" "not STE: names line 12 and the STE swap"
expect_no_match '[Cc]ommit' "$hook_out" "kept: nothing about commit"

sed -i.bak 's/^The export will commence at 02:00\.$/The export will start at 02:00./' "$doc"
rm -f "$doc.bak"
save
expect_exit 0 "$hook_status" "fixed: the hook exits 0"
expect_match '^$' "$hook_out" "fixed: the hook prints nothing"

# A broken words file stops each save with its reason.
echo "commence start" >"$ste"
save
expect_exit 2 "$hook_status" "broken: the hook exits 2, never 0"
expect_match '^Word check could not run: ~/\.config/zuko/ste-words\.tsv has no word rows\.$' "$hook_out" "broken: says why"
rm -f "$ste"
