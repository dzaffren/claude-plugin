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
