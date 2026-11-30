# e2e for story-flow: the after-save hook, as hooks.json wires it, tells
# Claude that the Approach of a new spec has no numbered steps, and goes quiet
# once the Approach walks Aisha's export with a Like and a Where it stops line.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

export HOME="$work/e2e-story-home" XDG_CONFIG_HOME="$work/e2e-story-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

repo=$(mktemp -d -p "$work")
g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }
git init -q -b main "$repo"
mkdir -p "$repo/docs/specs"
echo "# Raslaw" >"$repo/README.md"
g add -A
g commit -q -m "chore: start"
g checkout -q -b feat/refund-csv

doc="$repo/docs/specs/refund-csv.md"
write_doc() {  # write_doc <approach file>: refund-csv.md with that Approach
  {
    printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
    printf '## Technical plan\n\n### Approach\n\n'
    cat "$1"
    printf '\n### Changes\n\n| File | What changes | Why |\n| ---- | ------------ | --- |\n\n## Open items\n'
  } >"$doc"
}

# The command exactly as hooks.json runs it, with the plugin root set.
hook_cmd=$(python3 -c '
import json, sys
hooks = json.load(open(sys.argv[1]))["hooks"]["PostToolUse"]
print(next(h["command"] for group in hooks if group["matcher"] == "Write|Edit|MultiEdit"
           for h in group["hooks"] if "check-words.sh" in h["command"]))' "$scripts/../hooks/hooks.json")
expect_match 'check-words\.sh' "$hook_cmd" "hooks.json: the after-save hook runs check-words.sh"

save() {       # save: the PostToolUse call for a Write of $doc; sets $hook_out $hook_status
  local payload
  payload=$(python3 -c 'import json, sys; print(json.dumps({"hook_event_name": "PostToolUse", "tool_name": "Write",
    "tool_input": {"file_path": sys.argv[1], "content": open(sys.argv[1], encoding="utf-8").read()}}))' "$(native "$doc")")
  hook_out=$(cd "$repo" && CLAUDE_PROJECT_DIR="$repo" CLAUDE_PLUGIN_ROOT="$(dirname "$scripts")" bash -c "$hook_cmd" <<<"$payload" 2>&1)
  hook_status=$?
}

printf 'The export reads one month of refunds and writes one CSV file, which finance opens in Excel.\n' >"$work/prose.md"
write_doc "$work/prose.md"
save
expect_exit 2 "$hook_status" "prose Approach: the hook exits 2, so Claude reads the message"
expect_match '^Story check: docs/specs/refund-csv\.md$' "$hook_out" "prose Approach: names the doc"
expect_match '^- ### Approach has no numbered steps\. Walk one real example as 1\. 2\. 3\.$' "$hook_out" \
  "prose Approach: the missing steps line"
expect_match '^- ### Approach has no \*\*Like:\*\* line\. Add one analogy from ordinary life\.$' "$hook_out" \
  "prose Approach: the missing Like line"
expect_match '^- ### Approach has no \*\*Where it stops:\*\* line\. Say in one line where the analogy stops working\.$' \
  "$hook_out" "prose Approach: the missing Where it stops line"
expect_match '^Fix these now\. The check reads only docs that are new on this branch\.$' "$hook_out" \
  "prose Approach: tells Claude what to do"

cat >"$work/story.md" <<'EOF'
The export reads one month of refunds and writes one CSV file.

1. Aisha picks November 2026.
2. The export reads the 41 refunds.
3. It writes refunds-2026-11.csv.
4. Aisha opens it in Excel.

**Like:** a bank statement for one month, printed when you ask for it.

**Where it stops:** a statement is fixed once printed. This file is made fresh each time, so a late refund shows up.
EOF
write_doc "$work/story.md"
save
expect_exit 0 "$hook_status" "Aisha's story: the hook exits 0"
expect_match '^$' "$hook_out" "Aisha's story: the hook prints nothing"

# The Stop hook agrees once the story is there.
stop_out=$(cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$scripts/verify-gates.sh" <<<'{}' 2>&1)
expect_no_match 'Approach has no' "$stop_out" "Aisha's story: the Stop hook has no story line"
