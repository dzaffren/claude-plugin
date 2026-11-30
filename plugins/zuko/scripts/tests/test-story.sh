# story-flow: each new ## Interface and ### Approach tells one real example in
# numbered steps, then a **Like:** line and a **Where it stops:** line. The
# check runs lib/goal.py story in scratch git repos, because the verdict
# depends on what is on the base branch.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

# git reads this machine's global config from HOME; the scratch repos get an
# empty one.
export HOME="$work/story-home" XDG_CONFIG_HOME="$work/story-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }

new_repo() {   # a git repo on main with the old rm-forms spec, whose Approach is prose; path in $repo
  repo=$(mktemp -d -p "$work")
  git init -q -b main "$repo"
  mkdir -p "$repo/docs/specs"
  printf '# rm-forms\n\n**Version:** v1 · **Status:** Built · **Type:** Feature\n\n## Technical plan\n\n### Approach\n\nThe form posts to one handler.\n\n## Open items\n' \
    >"$repo/docs/specs/rm-forms.md"
  g add -A
  g commit -q -m "chore: start"
}

story_part() {   # story_part <part>: one part of a story
  case "$1" in
    steps) printf '1. Aisha picks November 2026.\n2. The export reads the 41 refunds.\n3. It writes refunds-2026-11.csv.\n4. Aisha opens it in Excel.\n\n' ;;
    one-step) printf '1. Aisha picks November 2026, and the export writes the file.\n\n' ;;
    code-steps) printf '```text\n1. Aisha picks November 2026.\n2. The export reads the 41 refunds.\n```\n\n' ;;
    prose) printf 'The export reads one month of refunds and writes one CSV file.\n\n' ;;
    like) printf '**Like:** a bank statement for one month, printed when you ask for it.\n\n' ;;
    stops) printf '**Where it stops:** a statement is fixed once printed. This file is made fresh each time.\n\n' ;;
    code-labels) printf '```markdown\n**Like:** a bank statement.\n\n**Where it stops:** it is fixed once printed.\n```\n\n' ;;
  esac
}

write_spec() {   # write_spec <approach parts>: a new refund-csv.md whose ### Approach has these parts
  {
    printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
    printf '## Technical plan\n\n### Approach\n\n'
    local part
    for part in $1; do story_part "$part"; done
    printf '### Changes\n\n1. One.\n2. Two.\n\n**Like:** a later section.\n\n**Where it stops:** it is not the Approach.\n\n'
    printf '## Open items\n'
  } >"$repo/docs/specs/refund-csv.md"
}

check_story() {  # check_story: goal.py story over both specs; sets story_out story_status
  story_out=$(python3 "$scripts/lib/goal.py" story "$repo" "$repo/docs/specs/rm-forms.md" "$repo/docs/specs/refund-csv.md" 2>&1)
  story_status=$?
}

new_repo; g switch -q -c feat/refund-csv
spec_doc='^.*/docs/specs/refund-csv\.md	'
steps_line='### Approach has no numbered steps\. Walk one real example as 1\. 2\. 3\.$'

# --- Scenario 1: an Approach with no numbered steps is caught after the save ---
write_spec "prose like stops"; check_story
expect_exit 0 "$story_status" "prose Approach: goal.py story exits 0 with its findings"
expect_match "${spec_doc}${steps_line}" "$story_out" "prose Approach: no numbered steps"
expect_exit 1 "$(grep -c . <<<"$story_out")" "prose Approach: one line only"

write_spec "prose one-step like stops"; check_story
expect_match "${spec_doc}${steps_line}" "$story_out" "a list with one item: no numbered steps"

write_spec "prose code-steps like stops"; check_story
expect_match "${spec_doc}${steps_line}" "$story_out" "steps inside a code block: do not count"

# The after-save hook prints the findings as a Story check block.
save() {         # save: check-words.sh on a Write of refund-csv.md; sets hook_out hook_status
  local payload
  payload=$(python3 -c 'import json, sys; print(json.dumps({"tool_input": {"file_path": sys.argv[1]}}))' \
    "$(native "$repo/docs/specs/refund-csv.md")")
  hook_out=$(cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$scripts/check-words.sh" <<<"$payload" 2>&1)
  hook_status=$?
}
write_spec "prose like stops"; save
expect_exit 2 "$hook_status" "hook, prose Approach: exits 2, so Claude reads the message"
expect_match '^Story check: docs/specs/refund-csv\.md$' "$hook_out" "hook, prose Approach: names the doc"
expect_match "^- ${steps_line}" "$hook_out" "hook, prose Approach: the missing steps line"
expect_match '^Fix these now\. The check reads only docs that are new on this branch\.$' "$hook_out" \
  "hook, prose Approach: tells Claude what to do"
expect_no_match 'Word check' "$hook_out" "hook, prose Approach: no word block when no word fails"

# --- Scenario 2: a story needs the analogy and where it stops working ---
like_line='### Approach has no \*\*Like:\*\* line\. Add one analogy from ordinary life\.$'
stops_line='### Approach has no \*\*Where it stops:\*\* line\. Say in one line where the analogy stops working\.$'
write_spec "prose steps"; check_story
expect_match "${spec_doc}${like_line}" "$story_out" "no Like: fails"
expect_match "${spec_doc}${stops_line}" "$story_out" "no Like and no Where it stops: that fails too"
expect_no_match 'numbered steps' "$story_out" "no Like: the steps pass"

write_spec "prose steps like"; check_story
expect_match "${spec_doc}${stops_line}" "$story_out" "Like with no Where it stops: fails"
expect_exit 1 "$(grep -c . <<<"$story_out")" "Like with no Where it stops: one line only"

write_spec "prose steps stops like"; check_story
expect_match "${spec_doc}${stops_line}" "$story_out" "Where it stops before the Like: fails"

write_spec "prose steps code-labels"; check_story
expect_match "${spec_doc}${like_line}" "$story_out" "labels inside a code block: no Like"
expect_match "${spec_doc}${stops_line}" "$story_out" "labels inside a code block: no Where it stops"

write_spec "prose steps like"; save
expect_exit 2 "$hook_status" "hook, no Where it stops: exits 2"
expect_match "^- ${stops_line}" "$hook_out" "hook, no Where it stops: the missing line"

# --- Scenario 3: a full story passes ---
write_spec "prose steps like stops"; check_story
expect_exit 0 "$story_status" "full story: exit 0"
expect_match '^$' "$story_out" "full story: prints nothing"
save
expect_exit 0 "$hook_status" "hook, full story: exits 0"
expect_match '^$' "$hook_out" "hook, full story: prints nothing"

write_interface() {   # write_interface <part>...: refund-csv.md whose ## Interface has three ### parts, the story in the last
  {
    printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
    printf '## Interface\n\nOne reader uses the file.\n\n### The file\n\nOne row per refund.\n\n### The columns\n\nDate, amount.\n\n### The export\n\n'
    local part
    for part in "$@"; do story_part "$part"; done
    printf '## Open items\n'
  } >"$repo/docs/specs/refund-csv.md"
}
write_interface steps like stops; check_story
expect_match '^$' "$story_out" "one story in an Interface with three ### parts: enough"
write_interface prose; check_story
expect_match "${spec_doc}## Interface has no numbered steps\\." "$story_out" "an Interface with no story: fails under its own heading"
expect_exit 3 "$(grep -c . <<<"$story_out")" "an Interface with no story: one line for each missing part"

# The Stop hook adds the same findings to its list.
stop() {         # stop: verify-gates.sh in $repo; sets stop_out stop_status
  stop_out=$(cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$scripts/verify-gates.sh" <<<'{}' 2>&1)
  stop_status=$?
}
write_spec "prose like stops"; stop
expect_match '^Spec gate check failed:$' "$stop_out" "Stop hook, prose Approach: the gate block"
expect_match "^- .*/docs/specs/refund-csv\\.md ${steps_line}" "$stop_out" "Stop hook, prose Approach: the missing steps line"
write_spec "prose steps like stops"; stop
expect_no_match 'Approach has no' "$stop_out" "Stop hook, full story: no story line"

# --- Scenario 4: a stop that explains a flow tells it as a story ---
zuko=$(dirname "$scripts")
section() { [ -f "$1" ] && awk -v h="## $2" '$0==h{f=1;next} /^## /{f=0} f' "$1" | tr '\n' ' ' | tr -s ' ' || echo "(missing: $1)"; }
stories=$(section "$zuko/references/voice.md" "Stories")
expect_match 'Tell how parts fit together, a flow or a sequence of steps as a story' "$stories" "voice.md: when a story is used"
expect_match '1\. \*\*One real example:\*\* real names, real dates, real numbers' "$stories" "voice.md: part 1, one real example"
expect_match '2\. \*\*Numbered steps:\*\* a numbered list of two or more steps, outside code\. Each step matches a box or an arrow in the diagram\.' \
  "$stories" "voice.md: part 2, numbered steps that match the diagram"
expect_match '3\. `\*\*Like:\*\*` one analogy from ordinary life, on one line\.' "$stories" "voice.md: part 3, the Like label"
expect_match '4\. `\*\*Where it stops:\*\*` one line on where the analogy stops working\.' "$stories" "voice.md: part 4, the Where it stops label"
expect_match 'A one-line answer, or a yes or no, gets no story and no analogy\.' "$stories" "voice.md: a one-line answer gets no story"
expect_match 'A small fix gets a small story: two steps and one short analogy\.' "$stories" "voice.md: a small fix gets a small story"
expect_match 'At a stop, the labels are `Like:` and `Where it stops:`' "$stories" "voice.md: the labels at a stop"
expect_match '^1$' "$(grep -c '^## Stories$' "$zuko/references/voice.md")" "voice.md: one ## Stories section"
expect_match '\|## Visuals over prose\|## Stories\|## Before you send\|' "$(grep '^## ' "$zuko/references/voice.md" | tr '\n' '|')" \
  "voice.md: ## Stories comes right after Visuals over prose"
expect_match 'A stop that explains a flow ends its details with a story, as `voice\.md` › "Stories" says\.' \
  "$(tr '\n' ' ' <"$zuko/references/brief.md" | tr -s ' ')" "brief.md: Where we are points to the story rule"

template=$(tr '\n' ' ' <"$zuko/skills/spec/references/spec-template.md" | tr -s ' ')
expect_match '## Interface .*\{a story, as voice\.md › "Stories" says: 1\. 2\. 3\. steps, then \*\*Like:\*\* and \*\*Where it stops:\*\*\} .*## Technical plan' \
  "$template" "spec template: the Interface asks for a story"
expect_match '### Approach .*\{a story, as voice\.md › "Stories" says: 1\. 2\. 3\. steps, then \*\*Like:\*\* and \*\*Where it stops:\*\*\} .*### Changes' \
  "$template" "spec template: the Approach asks for a story"
expect_match '## Today \{context diagram, then a story, as voice\.md › "Stories" says\}' \
  "$(tr '\n' ' ' <"$zuko/skills/shape/SKILL.md" | tr -s ' ')" "shape template: Today asks for a story with the diagram"

# --- Scenario 5: old docs and bug fixes ---
write_spec "prose"
echo "The form now posts twice as fast." >>"$repo/docs/specs/rm-forms.md"; check_story
expect_no_match 'rm-forms' "$story_out" "old rm-forms spec on main, edited on the branch: no line about its Approach"
rm_out=$(cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$scripts/check-words.sh" \
  <<<"{\"tool_input\": {\"file_path\": \"$(native "$repo/docs/specs/rm-forms.md")\"}}" 2>&1)
expect_no_match 'Story check' "$rm_out" "hook, old rm-forms spec: no Story check block"

printf '# fix-vat-rounding\n\n**Version:** v1 · **Status:** Draft · **Type:** Bug · **Project type:** CLI/Library\n\n**Path:** light.\n\n## Technical plan\n\n### Approach\n\nRound the VAT once, at the total.\n\n## Open items\n' \
  >"$repo/docs/specs/fix-vat-rounding.md"
bug_out=$(python3 "$scripts/lib/goal.py" story "$repo" "$repo/docs/specs/fix-vat-rounding.md" 2>&1)
expect_match "^.*/docs/specs/fix-vat-rounding\\.md	${steps_line}" "$bug_out" "new bug fix on the short route: still needs steps"
expect_match "^.*/docs/specs/fix-vat-rounding\\.md	${like_line}" "$bug_out" "new bug fix on the short route: still needs a Like line"

printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n## Problem\n\nFinance asks an engineer.\n\n## Open items\n' \
  >"$repo/docs/specs/refund-csv.md"; check_story
expect_match '^$' "$story_out" "new doc with no Interface or Approach yet: no line"

# No base branch: nothing is judged, and one note says so.
repo=$(mktemp -d -p "$work"); git init -q -b trunk "$repo"; mkdir -p "$repo/docs/specs"
write_spec "prose"
trunk_out=$(python3 "$scripts/lib/goal.py" story "$repo" "$repo/docs/specs/refund-csv.md" 2>&1)
expect_match '^note	no base branch, so the story check judged no doc$' "$trunk_out" "no base branch: one note"
save
expect_exit 0 "$hook_status" "hook, no base branch: exits 0"
expect_match '^$' "$hook_out" "hook, no base branch: prints nothing"
