# idea-goal: each shape and spec states the idea's goal, and each stop shows
# it. The stage rules are prompt text, so scenarios 1 to 4 check the text.
# Scenario 5 runs lib/goal.py in scratch git repos.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

zuko=$(dirname "$scripts")
goal_md="$zuko/references/goal.md"

squeezed() { [ -f "$1" ] && tr '\n' ' ' <"$1" | tr -s ' ' || echo "(missing: $1)"; }
section() { [ -f "$1" ] && awk -v h="## $2" '$0==h{f=1;next} /^## /{f=0} f' "$1" | tr '\n' ' ' | tr -s ' ' || echo "(missing: $1)"; }

goal=$(squeezed "$goal_md")

# --- Scenario 1: /shape locks the goal only after the read-back ---
shape=$(squeezed "$zuko/skills/shape/SKILL.md")
expect_match 'references/goal\.md' "$shape" "shape: names goal.md"
expect_no_match 'three to five questions' "$shape" "shape: no question limit"
expect_match 'until the three lock tests in `goal\.md` pass' "$shape" "shape step 1: asks until the lock tests pass"
expect_match '\*\*Status:\*\* Shaped ## Brief .* ## Goal .* ## Problem' "$shape" "shape template: ## Goal comes before ## Problem"
expect_match '\| # \| Slice \| Completes \| What ships \| Why this order \|' "$shape" \
  "shape template: the slice table has a Completes column after Slice"
expect_match 'Claude tells the idea back as a story, with a real example' "$goal" "goal.md: lock test 1, the story"
expect_match 'Each point has a yes-or-no test' "$goal" "goal.md: lock test 2, a test for each point"
expect_match 'The user answers "Yes, that.s it"' "$goal" "goal.md: lock test 3, the user says yes"
expect_match '\*\*Locked:\*\* 2026-12-02, by the user after the read-back\. ' "$goal" "goal.md: the shape's Locked line"
expect_match 'One goal line, then two to four numbered points\.' "$goal" "goal.md: one goal line and 2 to 4 points"
expect_match 'Each Completes cell is point numbers, such as `1` or `1, 2`, or the word `none`\.' "$goal" \
  "goal.md: the Completes cell format"
expect_match 'The question is "Is that the goal\?", with the answers "Yes, that.s it" and "Not yet"\.' "$goal" \
  "goal.md: the read-back question"
expect_match 'A typed reply is a correction: `/shape` asks again and prints a new read-back\.' "$goal" \
  "goal.md: a correction asks again"

# --- Scenario 2: /spec copies the goal in, or asks for one ---
spec=$(squeezed "$zuko/skills/spec/SKILL.md")
orient=$(section "$zuko/skills/spec/SKILL.md" "Before pause 1 — orient")
template=$(squeezed "$zuko/skills/spec/references/spec-template.md")
expect_match 'references/goal\.md' "$spec" "spec: names goal.md"
expect_match "Copy the shape's \`## Goal\` into the spec" "$orient" "spec orient: copies the shape's goal"
expect_match 'from its Completes cell' "$orient" "spec orient: marks this slice's points from the Completes cell"
expect_match 'no shape, or a shape with no `## Goal`, pause 1 asks for a goal line and its Done when points' "$orient" \
  "spec orient: no goal in the shape, pause 1 asks for one"
expect_match 'This holds on the short route \(light path\) too\.' "$orient" "spec orient: the short route needs a goal too"
expect_match '\*\*Depends on:\*\* .* ## Goal .* ## Problem' "$template" "spec template: ## Goal comes before ## Problem"
expect_match 'end with "_This slice completes it\._"' "$goal" "goal.md: the spec marks this slice's points"
expect_match '\*\*Locked:\*\* 2026-12-02, by the user after the read-back\. Copied from the shape\.' "$goal" \
  "goal.md: the spec's Locked line names the shape"
expect_match '"\*\*Locked:\*\* 2026-12-02, by the user at pause 1\."' "$goal" "goal.md: a goal asked at pause 1"

# --- Scenario 3: each stop opens with the goal ---
opening='with the goal, as `goal\.md` › "The opening of each stop" says'
expect_match "$opening" "$(section "$zuko/skills/spec/SKILL.md" "Pause 1 — scope and acceptance")" "spec pause 1: the stop opens with the goal"
expect_match "$opening" "$(section "$zuko/skills/spec/SKILL.md" "Pause 2 — the interface")" "spec pause 2: the stop opens with the goal"
expect_match "$opening" "$(section "$zuko/skills/spec/SKILL.md" "Pause 3 — technical and ship plan")" "spec pause 3: the stop opens with the goal"
expect_match "in the terminal, open $opening\\. Then print the problem" "$shape" "shape step 6: the terminal print opens with the goal"
build_report=$(awk '/^### 7\. Report/{f=1;next} /^#{2,3} /{f=0} f' "$zuko/skills/build/SKILL.md" | tr '\n' ' ' | tr -s ' ')
expect_match "$opening" "$build_report" "build report: the last reply opens with the goal"
for stage in review:"Report and fix" ship:"Close out"; do
  expect_match "references/goal\\.md" "$(squeezed "$zuko/skills/${stage%%:*}/SKILL.md")" "${stage%%:*}: names goal.md"
  expect_match "$opening" "$(section "$zuko/skills/${stage%%:*}/SKILL.md" "${stage#*:}")" \
    "${stage%%:*} ${stage#*:}: the last reply opens with the goal"
done
expect_match 'references/goal\.md' "$(squeezed "$zuko/skills/build/SKILL.md")" "build: names goal.md"
stop=$(section "$goal_md" "The opening of each stop")
expect_match 'Goal: Finance pulls any month of refunds into a spreadsheet, without asking an engineer\. 1\. Any month <- this slice' \
  "$stop" "goal.md opening: the goal line, then the points with this slice marked"
expect_match '`/shape` prints no "this slice" marks\.' "$stop" "goal.md opening: /shape marks no slice"
expect_match 'opens with one line: `Goal: none, older shape\.`' "$stop" "goal.md opening: an old doc gets one line"
expect_match 'Nothing is written into the old file\.' "$stop" "goal.md opening: an old doc is not changed"
expect_match 'Progress notes do not repeat it\.' "$stop" "goal.md opening: only the stops"

# --- Scenario 4: an answer at a pause does not change the goal ---
fit=$(section "$goal_md" "An answer that does not fit the goal")
change=$(section "$goal_md" "Changing the goal")
expect_match 'No answer at a pause changes a locked goal\.' "$fit" "goal.md: a pause answer never changes the goal"
expect_match 'That answer does not fit the goal: "also email the file to the bank every Friday" is not in it\. To change the goal, run /shape continue refund-export\.' \
  "$fit" "goal.md: the does-not-fit line"
expect_match 'the answer is not taken' "$fit" "goal.md: the answer is not taken"
expect_match 'runs the same read-back and the three lock tests' "$change" "goal.md: /shape continue runs the lock tests again"
expect_match 'writes a new Locked line and adds a Resolved row with the old goal' "$change" "goal.md: the old goal stays as a Resolved row"
expect_match 'copies the new goal into each spec of the idea that is not Shipped\. A Shipped spec keeps the goal that it shipped with\.' \
  "$change" "goal.md: specs that are not Shipped get the new goal"
expect_match 'An answer that would change the goal gets the "does not fit the goal" line, as `goal\.md` says\.' "$spec" \
  "spec: a pause answer that changes the goal is not taken"
expect_match 'A request to change the goal runs the read-back again, as `goal\.md` › "Changing the goal" says\.' "$shape" \
  "shape resuming: a goal change runs the read-back again"

# --- Scenario 5: a new shape or spec with no Goal fails the check ---
# git reads this machine's global config from HOME; the scratch repos get an
# empty one.
export HOME="$work/goal-home" XDG_CONFIG_HOME="$work/goal-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }

new_repo() {   # new_repo [branch]: a git repo with one commit on branch (main); path in $repo
  repo=$(mktemp -d -p "$work")
  git init -q -b "${1:-main}" "$repo"
  mkdir -p "$repo/docs/specs/guard-leads"
  printf '# Guard leads\n\n**Project type:** CLI/Library · **Status:** Shaped\n\n## Problem\n\nThe guards miss leads.\n\n## Open items\n' \
    >"$repo/docs/specs/guard-leads/shape.md"
  g add -A
  g commit -q -m "chore: start"
}

# Each new doc opens with a ## Brief (cto-brief).
brief='## Brief\n\n**Where we are**\n\n- The shape is written.\n\n**Your call**\n\n- None.\n\n**Next:** `/spec refund-csv`\n\n'

goal_section() {   # goal_section <points> [locked]: a ## Goal with that many points
  echo "## Goal"
  echo
  [ "${2:-yes}" = yes ] && { echo "**Locked:** 2026-12-02, by the user after the read-back."; echo; }
  echo "Finance pulls any month of refunds into a spreadsheet, without asking an engineer."
  echo
  echo "Done when:"
  echo
  local n
  for n in $(seq 1 "$1"); do echo "$n. **Point $n.** Finance checks point $n."; done
  echo
}

new_shape() {      # new_shape <goal: yes|no|N points|nolock|noline> <completes header: yes|no> <cell 3> [second table: yes]
  local doc="$repo/docs/specs/refund-export/shape.md"
  mkdir -p "$(dirname "$doc")"
  {
    printf '# Refund export\n\n**Project type:** CLI/Library · **Status:** Shaped\n\n'
    printf "$brief"
    case "$1" in
      yes) goal_section 3 ;;
      nolock) goal_section 3 no ;;
      noline) printf '## Goal\n\n**Locked:** 2026-12-02, by the user after the read-back.\n\nDone when:\n\n1. **One.** Finance checks one.\n2. **Two.** Finance checks two.\n\n' ;;
      no) ;;
      *) goal_section "$1" ;;
    esac
    printf '## Problem\n\nFinance asks an engineer for each month of refunds.\n\n## Slices\n\n'
    if [ "$2" = yes ]; then
      printf '| # | Slice | Completes | What ships | Why this order |\n|---|-------|-----------|------------|----------------|\n'
      printf '| 1 | refund-csv | 1, 2 | a CSV | first |\n| 2 | finance-button | 3 | a button | second |\n| 3 | vat-columns | %s | VAT | last |\n' "$3"
    else
      printf '| # | Slice | What ships | Why this order |\n|---|-------|------------|----------------|\n| 1 | refund-csv | a CSV | first |\n'
    fi
    [ "${4:-}" = yes ] && printf '\n| Stage | Today | After |\n|-------|-------|-------|\n| /build | asks | decides |\n'
    printf '\n```markdown\n## Goal\n```\n\n## Open items\n'
  } >"$doc"
}

new_spec() {       # new_spec <goal: yes|no>
  local doc="$repo/docs/specs/refund-csv.md"
  {
    printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
    printf "$brief"
    [ "$1" = yes ] && goal_section 3
    printf '## Problem\n\nFinance asks an engineer.\n\n## Open items\n'
  } >"$doc"
}

check_goal() {     # check_goal: goal.py over every doc; sets goal_out goal_status
  goal_out=$(python3 "$scripts/lib/goal.py" check "$repo" "$repo/docs/specs/guard-leads/shape.md" \
    "$repo"/docs/specs/refund-export/shape.md "$repo"/docs/specs/refund-csv.md 2>&1)
  goal_status=$?
}

shape_doc='docs/specs/refund-export/shape\.md'
new_repo; g switch -q -c feat/refund-export

new_shape no yes none; new_spec yes; check_goal
expect_exit 0 "$goal_status" "no Goal: goal.py exits 0 with its findings"
expect_match "^.*/$shape_doc	has no ## Goal section\. A new shape or spec states its goal\.\$" "$goal_out" "no Goal: the shape fails"
expect_no_match 'guard-leads' "$goal_out" "no Goal: the old shape on main gets no line"
expect_no_match 'refund-csv\.md' "$goal_out" "no Goal: the spec with a Goal passes"

new_shape yes yes none; new_spec no; check_goal
expect_match "^.*/docs/specs/refund-csv\.md	has no ## Goal section\. A new shape or spec states its goal\.\$" "$goal_out" "spec with no Goal: fails"
expect_no_match "$shape_doc" "$goal_out" "full Goal and Completes: the shape passes"

new_spec yes
for case in "nolock|## Goal has no \*\*Locked:\*\* line\." "noline|## Goal has no goal line before its Done when points\." \
            "1|## Goal has 1 Done when point\. Write 2 to 4\." "5|## Goal has 5 Done when points\. Write 2 to 4\."; do
  new_shape "${case%%|*}" yes none; check_goal
  expect_match "^.*/$shape_doc	${case#*|}\$" "$goal_out" "Goal ${case%%|*}: ${case#*|}"
done

new_shape yes no; check_goal
expect_match "^.*/$shape_doc	has a slice table with no Completes column\.\$" "$goal_out" "no Completes column: fails"

new_shape yes yes "supports 3"; check_goal
expect_match "^.*/$shape_doc	slice vat-columns has Completes \"supports 3\"\. Write point numbers, such as \"1, 2\", or \"none\"\.\$" \
  "$goal_out" "Completes text: fails"
new_shape yes yes 5; check_goal
expect_match "^.*/$shape_doc	slice vat-columns has Completes \"5\", and the Goal has no point 5\.\$" "$goal_out" "Completes number with no point: fails"
expect_exit 1 "$(grep -c . <<<"$goal_out")" "Completes number with no point: one line only"

new_shape yes yes "3"; check_goal
expect_match '^$' "$goal_out" "every doc right: no line"

new_shape yes yes "3" yes; check_goal
expect_match '^$' "$goal_out" "a second table under ## Slices: not read"

# Committed on the branch is still new: only the base branch makes a doc old.
g add -A; g commit -q -m "docs: refund export"
new_shape no yes none; g commit -q -am "docs: drop the goal"; check_goal
expect_match "^.*/$shape_doc	has no ## Goal section" "$goal_out" "committed on the branch: still judged"

# No base branch: nothing is judged, and one note says so.
new_repo trunk; new_shape no no; check_goal
expect_exit 0 "$goal_status" "no base branch: exit 0"
expect_match '^note	no base branch, so the goal check judged no doc$' "$goal_out" "no base branch: one note"
expect_no_match 'has no ## Goal' "$goal_out" "no base branch: no doc judged"

# git fails: exit 2 with the reason.
new_repo; g switch -q -c feat/refund-export; new_shape no yes none
stub="$work/goal-stub"; mkdir -p "$stub"
printf '#!/bin/sh\ncase " $* " in *" ls-tree "*) echo "fatal: not a tree object" >&2; exit 128 ;; esac\nexec "%s" "$@"\n' \
  "$(command -v git)" >"$stub/git"
chmod +x "$stub/git"
goal_out=$(PATH="$stub:$PATH" python3 "$scripts/lib/goal.py" check "$repo" "$repo/docs/specs/refund-export/shape.md" 2>&1)
expect_exit 2 "$?" "git fails: exit 2"
expect_match '^goal\.py: git ls-tree .*not a tree object' "$goal_out" "git fails: says why"

if deny r "$repo/docs/specs/refund-export/shape.md"; then
  goal_out=$(python3 "$scripts/lib/goal.py" check "$repo" "$repo/docs/specs/refund-export/shape.md" 2>&1)
  expect_exit 2 "$?" "unreadable doc: exit 2"
  expect_match '^goal\.py: cannot read .*shape\.md' "$goal_out" "unreadable doc: says which"
  allow "$repo/docs/specs/refund-export/shape.md"
else
  skip "unreadable doc: exit 2" "this machine cannot deny a read"
fi

goal_out=$(python3 "$scripts/lib/goal.py" 2>&1)
expect_exit 2 "$?" "no arguments: exit 2"
expect_match '^usage: goal\.py check <project dir> <path>\.\.\.$' "$goal_out" "no arguments: prints the usage"
