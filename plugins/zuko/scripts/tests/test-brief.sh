# cto-brief: each stop prints Goal, Where we are, Your call and Next, and each
# shape and spec opens with a ## Brief. The stage rules are prompt text, so
# scenarios 1 to 4 check the text. Scenario 5 runs lib/goal.py in scratch git
# repos.
# Sourced by run.sh, which provides $scripts, $work and the expect_* helpers.

zuko=$(dirname "$scripts")
brief_md="$zuko/references/brief.md"

squeezed() { [ -f "$1" ] && tr '\n' ' ' <"$1" | tr -s ' ' || echo "(missing: $1)"; }
section() { [ -f "$1" ] && awk -v h="## $2" '$0==h{f=1;next} /^## /{f=0} f' "$1" | tr '\n' ' ' | tr -s ' ' || echo "(missing: $1)"; }

brief=$(squeezed "$brief_md")
parts='in the four parts of `brief\.md` › "A stop in the terminal"'

# --- Scenario 1: a stop prints the four parts, with the details under Where we are ---
terminal=$(section "$brief_md" "A stop in the terminal")
expect_match '^ *Each stop prints these four parts, in this order, with these labels:' "$terminal" "brief.md: the four parts, in order"
expect_match 'Goal: Finance pulls .* Where we are - Pause 1 of refund-csv is written\. .* Your call 1\. .* Next Answer the 2 questions' \
  "$terminal" "brief.md: the example has Goal, Where we are, Your call and Next, in that order"
expect_match '\*\*Where we are:\*\* one line for each change since the last stop, then the details for this stop, from the table below\. A diagram is in ASCII' \
  "$terminal" "brief.md: Where we are starts with the changes, then the details"
expect_match '\*\*Next:\*\* one action or one command\.' "$terminal" "brief.md: Next is one action"
stops=$(section "$brief_md" "What each stop puts in its parts")
for row in '`/shape`, at its end' '`/spec` pause 1' '`/spec` pause 2' '`/spec` pause 3' '`/build`, at its end' \
           '`/review`, at its end' '`/ship`, before the push' '`/ship`, before the merge' '`/ship`, at its end'; do
  expect_match "\\| ${row//\//\\/} \\|" "$stops" "brief.md table: a row for $row"
done
expect_match 'A small fix on the short route uses the same four parts\.' "$brief" "brief.md: the short route uses the four parts"
expect_match 'Progress notes stay as they are\.' "$brief" "brief.md: progress notes stay as they are"
goal_stop=$(section "$zuko/references/goal.md" "The opening of each stop")
expect_match 'A stop is each one that `brief\.md` › "The brief" lists\.' "$goal_stop" "goal.md opening: the stops are the ones brief.md lists"
expect_no_match 'A stop is each `/spec` pause' "$goal_stop" "goal.md opening: no second copy of the stop list"

spec_md="$zuko/skills/spec/SKILL.md"
expect_match 'references/brief\.md' "$(squeezed "$spec_md")" "spec: reads brief.md"
for pause in "1:Pause 1 — scope and acceptance" "2:Pause 2 — the interface" "3:Pause 3 — technical and ship plan"; do
  expect_match "$parts, with the details that its table gives for pause ${pause%%:*}\\." "$(section "$spec_md" "${pause#*:}")" \
    "spec pause ${pause%%:*}: the stop prints the four parts"
done
shape_md="$zuko/skills/shape/SKILL.md"
expect_match 'references/brief\.md' "$(squeezed "$shape_md")" "shape: reads brief.md"
expect_match "$parts, with the details that its table gives for \`/shape\`\\." "$(squeezed "$shape_md")" \
  "shape step 6: the last reply prints the four parts"
ship_md="$zuko/skills/ship/SKILL.md"
expect_match 'references/brief\.md' "$(squeezed "$ship_md")" "ship: reads brief.md"
expect_match "\\*\\*Ask before pushing\\.\\*\\* Print the ask $parts, with the details that its table gives before the push\\." \
  "$(squeezed "$ship_md")" "ship: the ask before the push prints the four parts"
expect_match "Ask before merging\\. Print the ask $parts, with the details that its table gives before the merge\\." \
  "$(section "$ship_md" "Merge")" "ship: the ask before the merge prints the four parts"
expect_match "$parts, with the details that its table gives for the end of \`/ship\`\\." "$(section "$ship_md" "Close out")" \
  "ship close out: the last reply prints the four parts"

# --- Scenario 2: each item under Your call says how it fits the goal ---
tags=$(section "$brief_md" "The tags under Your call")
expect_match '\| `fits Done when 2` \| The answer changes how point 2 is met\. Name each point that it touches: `fits Done when 1, 3`\. \|' \
  "$tags" "brief.md tags: fits Done when names each point"
expect_match '\| `detail only` \| The answer changes no point\. It is still asked \(D39\)\. \|' "$tags" \
  "brief.md tags: detail only, and still asked"
expect_match 'A doc with no goal \(`Goal: none, older shape\.`\) gets no tags\.' "$tags" "brief.md tags: an old doc gets no tags"
expect_match 'An answer that would change the goal gets the "does not fit the goal" line from `goal\.md`\.' "$tags" \
  "brief.md tags: an answer that changes the goal"
expect_match 'with its tag, as "The tags under Your call" says\. The question prompt then asks each one\.' "$terminal" \
  "brief.md: each Your call item has a tag, and the prompt still asks it"

# --- Scenario 3: a stage that never asks lists the choices it made alone ---
expect_match 'Nothing waits → `Your call: none`\.' "$terminal" "brief.md: Your call: none when nothing waits"
for stage in build:"7. Report" review:"Report and fix"; do
  file="$zuko/skills/${stage%%:*}/SKILL.md"
  expect_match 'references/brief\.md' "$(squeezed "$file")" "${stage%%:*}: reads brief.md"
  stop=$(awk -v h="${stage#*:}" '$0=="## " h || $0=="### " h {f=1;next} f && /^#{2,3} [^#]/{f=0} f' "$file" | tr '\n' ' ' | tr -s ' ')
  expect_match "$parts, with the details that its table gives for the end of \`/${stage%%:*}\`\\." "$stop" \
    "${stage%%:*} ${stage#*:}: the last reply prints the four parts"
  expect_match 'Your call lists each `Decided alone` row that this run added, with its Undo\. No row → `Your call: none`\.' "$stop" \
    "${stage%%:*} ${stage#*:}: Your call lists the choices made alone"
done

# --- Scenario 4: each shape and spec opens with the brief, and each stage keeps it current ---
expect_match '## The brief at the top of a doc Each new shape and spec has one `## Brief` section\. It is the first `## ` heading, and `## Goal` comes right after it' \
  "$brief" "brief.md: one ## Brief, first, right above ## Goal"
expect_match 'In a spec it goes after the two-sentence summary\. In a shape it goes after the Project type line\.' "$brief" \
  "brief.md: where the brief goes in a spec and in a shape"
expect_match '## Brief _Updated 2026-12-03 by /spec refund-csv pause 3\._ \*\*Where we are\*\* .* \*\*Your call\*\* .* \*\*Next:\*\* `/build refund-csv` ## Goal' \
  "$brief" "brief.md: the example has Updated, Where we are, Your call and Next, right above ## Goal"
expect_match 'Each stop rewrites the whole section, and its Updated line names the stop\.' "$brief" "brief.md: each stop rewrites it"
expect_match '\*\*Status:\*\* Shaped ## Brief \{Where we are, Your call and Next, as brief\.md says\} ## Goal ' "$(squeezed "$shape_md")" \
  "shape template: ## Brief after the Project type line, right above ## Goal"
expect_match '\{Two sentences: what ships and why now\.\} ## Brief .* ## Goal ' "$(squeezed "$zuko/skills/spec/references/spec-template.md")" \
  "spec template: ## Brief after the summary, right above ## Goal"
rewrite='Rewrite the (spec|shape).s `## Brief` to match, as `brief\.md` › "The brief at the top of a doc" says\.'
expect_match "$rewrite" "$(squeezed "$shape_md")" "shape: rewrites the brief at its end"
for pause in "1:Pause 1 — scope and acceptance" "2:Pause 2 — the interface" "3:Pause 3 — technical and ship plan"; do
  expect_match "$rewrite" "$(section "$spec_md" "${pause#*:}")" "spec pause ${pause%%:*}: rewrites the brief"
done
expect_match "$rewrite" "$(squeezed "$zuko/skills/build/SKILL.md")" "build: rewrites the brief"
expect_match "$rewrite Commit it with the fixes\\." "$(section "$zuko/skills/review/SKILL.md" "Report and fix")" "review: rewrites the brief with the fixes"
expect_match 'The spec.s `## Brief`: rewrite it as it will read after the merge, as `brief\.md` › "The brief at the top of a doc" says\. Where we are says the slice is Shipped, and Next is the next slice.s `/spec` command\.' \
  "$(section "$ship_md" "Refresh the overview")" "ship refresh: rewrites the brief as it reads after the merge"

# --- Scenario 5: a new doc with no brief fails the check ---
# git reads this machine's global config from HOME; the scratch repos get an
# empty one.
export HOME="$work/brief-home" XDG_CONFIG_HOME="$work/brief-home/.config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"

g() { git -C "$repo" -c user.name=Zuko -c user.email=zuko@example.com -c commit.gpgsign=false "$@"; }

new_repo() {   # a git repo on main with the old rm-forms spec, which has no Brief; path in $repo
  repo=$(mktemp -d -p "$work")
  git init -q -b main "$repo"
  mkdir -p "$repo/docs/specs"
  printf '# rm-forms\n\n**Version:** v1 · **Status:** Built · **Type:** Feature\n\n## Problem\n\nThe forms are slow.\n\n## Open items\n' \
    >"$repo/docs/specs/rm-forms.md"
  g add -A
  g commit -q -m "chore: start"
}

brief_part() {   # brief_part <part>: one part of a ## Brief
  case "$1" in
    where) printf '**Where we are**\n\n- Pause 3 is written: the technical plan.\n\n' ;;
    call) printf '**Your call**\n\n- None. Running `/build refund-csv` approves the plan.\n\n' ;;
    next) printf '**Next:** `/build refund-csv`\n\n' ;;
  esac
}

write_spec() {   # write_spec <layout>: refund-csv.md with its sections in this order
  {
    printf '# refund-csv\n\n**Version:** v1 · **Status:** Draft · **Type:** Feature · **Project type:** CLI/Library\n\n'
    printf 'Finance exports a month of refunds. It ships first.\n\n'
    local part
    for part in $1; do
      case "$part" in
        brief) printf '## Brief\n\n_Updated 2026-12-03 by /spec refund-csv pause 3._\n\n'; brief_part where; brief_part call; brief_part next ;;
        brief-no-call) printf '## Brief\n\n'; brief_part where; brief_part next ;;
        brief-no-where) printf '## Brief\n\n'; brief_part call; brief_part next ;;
        brief-no-next) printf '## Brief\n\n'; brief_part where; brief_part call ;;
        goal) printf '## Goal\n\n**Locked:** 2026-12-02, by the user at pause 1.\n\nFinance pulls any month of refunds.\n\nDone when:\n\n1. **Any month.** One.\n2. **No engineer.** Two.\n\n' ;;
        problem) printf '## Problem\n\nFinance asks an engineer.\n\n' ;;
      esac
    done
    printf '```markdown\n## Brief\n```\n\n## Open items\n'
  } >"$repo/docs/specs/refund-csv.md"
}

check_brief() {  # check_brief: goal.py over both specs; sets brief_out brief_status
  brief_out=$(python3 "$scripts/lib/goal.py" check "$repo" "$repo/docs/specs/rm-forms.md" "$repo/docs/specs/refund-csv.md" 2>&1)
  brief_status=$?
}

new_repo; g switch -q -c feat/refund-csv
echo "The forms take four seconds." >>"$repo/docs/specs/rm-forms.md"

spec_doc='^.*/docs/specs/refund-csv\.md	'
write_spec "goal problem"; check_brief
expect_exit 0 "$brief_status" "no Brief: goal.py exits 0 with its findings"
expect_match "${spec_doc}has no ## Brief at its top\\. A new shape or spec opens with it\\.\$" "$brief_out" "no Brief: fails"
expect_no_match 'rm-forms' "$brief_out" "no Brief: the old rm-forms spec on main gets no line"

write_spec "goal brief problem"; check_brief
expect_match "${spec_doc}has no ## Brief at its top\\." "$brief_out" "Brief second: fails as not at the top"

write_spec "brief problem goal"; check_brief
expect_match "${spec_doc}## Brief is not right above ## Goal\\.\$" "$brief_out" "Problem between Brief and Goal: fails"

for part in where:"Where we are" call:"Your call" next:"Next"; do
  write_spec "brief-no-${part%%:*} goal problem"; check_brief
  expect_match "${spec_doc}## Brief has no \\*\\*${part#*:}\\*\\* part\\.\$" "$brief_out" "Brief with no ${part#*:}: fails"
  expect_exit 1 "$(grep -c . <<<"$brief_out")" "Brief with no ${part#*:}: one line only"
done

write_spec "brief goal problem"; check_brief
expect_match '^$' "$brief_out" "Brief first, right above Goal, with every part: no line"

write_spec "problem"; check_brief
expect_match "${spec_doc}has no ## Brief at its top\\." "$brief_out" "no Brief and no Goal: the Brief line"
expect_no_match 'not right above' "$brief_out" "no Brief and no Goal: no line about the order"
