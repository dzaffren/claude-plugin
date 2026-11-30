# git cat-file -e cannot tell a missing path from a git failure

**Learned:** 2026-11-30 · **From:** /build idea-goal

The idea-goal plan asked `goal.py` to find an old doc with
`git cat-file -e <base>:<path>`. A path that is not on the base branch exits
128 with "fatal: path ... does not exist". A bad commit, or a folder git
cannot enter, also exits 128. So the check could not tell "this doc is new"
from "git broke", and a git failure would have judged every doc as new.

## The rule

To ask whether a path is on a commit, use
`git ls-tree --name-only -z <commit> -- <path>`. It prints nothing and exits 0
when the path is not there, and fails only when git fails. Check the exit
code of each git call that a plan names before the code depends on it.
