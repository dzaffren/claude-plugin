# Another session can switch the shared checkout under you

**Learned:** 2026-11-30 · **From:** /build stdin-git

The spec for stdin-git was written on `fix/stdin-git` in the main checkout.
Before the commit, a second session switched that checkout to
`feat/smell-list` and rebased it. The spec commit landed on `feat/smell-list`,
and the other session pushed it into PR #165. Taking it out needed a force
push, which the guard blocks. The PR was squash-merged before anyone
pushed, and only its own files went in.

## The rule

Work on a slice in its own worktree, such as `.claude/worktrees/{slice}`, and
not in the main checkout. Other sessions use the main checkout. Before each
commit in a shared checkout, run `git branch --show-current`.
