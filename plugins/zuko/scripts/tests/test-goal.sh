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
expect_match '\*\*Status:\*\* Shaped ## Goal .* ## Problem' "$shape" "shape template: ## Goal comes before ## Problem"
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
