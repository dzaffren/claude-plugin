# scripts/load-ste-words.sh -- the SessionStart line that says whether the STE
# part of the word check is on (docs/specs/ste-dictionary.md, scenario 4, O8).
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

# Python on Windows finds the home through USERPROFILE, so set both.
export HOME="$work/ste-status-home" USERPROFILE="$work/ste-status-home"
ste="$HOME/.config/zuko/ste-words.tsv"
mkdir -p "$(dirname "$ste")"

load() {       # load: sets $load_out $load_status
  load_out=$(cd "$work" && CLAUDE_PROJECT_DIR="$work" bash "$scripts/load-ste-words.sh" 2>&1)
  load_status=$?
}

load
expect_exit 0 "$load_status" "none: exits 0"
expect_match '^STE words file: none at ~/\.config/zuko/ste-words\.tsv\. The zuko word list runs alone\.$' "$load_out" \
  "none: says the zuko word list runs alone"

printf '# a comment\ncommence\tstart\nensure\tmake sure\napproximately\tabout\n' >"$ste"
load
expect_exit 0 "$load_status" "found: exits 0"
expect_match '^STE words file: 3 words from ~/\.config/zuko/ste-words\.tsv, 9 kept\.$' "$load_out" \
  "found: the word count and the kept count (O8)"

printf 'commence\tstart\n' >"$ste"
load
expect_match '^STE words file: 1 word from ~/\.config/zuko/ste-words\.tsv, 9 kept\.$' "$load_out" "found: one row is one word"

for n in $(seq 1 1412); do printf 'q%s\tplain\n' "$n"; done >"$ste"
load
expect_match '^STE words file: 1,412 words from ' "$load_out" "found: a count over 999 has a comma"

for n in $(seq 1 1412); do echo "commence start"; done >"$ste"
load
expect_exit 0 "$load_status" "broken: still exits 0, never blocks a session"
expect_match '^STE words file: ~/\.config/zuko/ste-words\.tsv has no word rows\. Each save of a shape or spec stops until it is fixed\.$' \
  "$load_out" "broken: says the saves stop until it is fixed"

count=$(grep -c . <<<"$load_out")
expect_exit 1 "$count" "broken: one line only"
rm -f "$ste"

# The line is wired as a SessionStart hook.
expect_match 'load-ste-words\.sh' "$(python3 -c '
import json, sys
for group in json.load(open(sys.argv[1]))["hooks"]["SessionStart"]:
    for hook in group["hooks"]:
        print(hook["command"])' "$scripts/../hooks/hooks.json")" "hooks.json: SessionStart runs load-ste-words.sh"
