# open(path, "w") empties the file before the read in the same line

**Learned:** 2026-11-30 · **From:** rebasing target-wrappers for strix-findings

`open(p, "w").write(fix(open(p).read()))` emptied `README.md` during a
conflict fix. Python opens the outer file for writing first, which truncates
it, and only then runs the inner read, which gets an empty string.

## The rule

Read the file into a name on one line, and write it on the next:
`s = open(p).read()`, then `open(p, "w").write(fix(s))`. After a scripted
edit, run `git diff --stat` and look for a file that lost every line.
