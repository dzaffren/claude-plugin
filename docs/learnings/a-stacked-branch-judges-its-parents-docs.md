# A new-doc check on a stacked branch judges the parent slices' docs too

**Learned:** 2026-11-30 · **From:** /build story-flow

story-flow was built on `feat/cto-brief`, which sits on `feat/idea-goal`.
Neither parent had merged to `main`, so `idea-goal.md` and `cto-brief.md`
were new against the merge-base with `main`. The new story check judged
them, and the Stop hook failed on two specs that this slice never wrote.
cto-brief hit the same thing with its brief check (its O9).

## The rule

When a slice adds a check that reads only new docs, and its branch is
stacked on unmerged slices, run `goal.py` (or the new check) over every doc
that `stop_scope.py` lists before the last commit. Give each parent spec what
the check needs, in its own commit, and add a choice-made-alone row that names
it. Once the parents merge to `main`, the check no longer reads them.
