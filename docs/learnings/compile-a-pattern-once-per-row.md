# Compile a pattern once for each row, not once for each line

**Learned:** 2026-11-29 · **From:** /spec ste-dictionary

`words.py` called `glossary.use(word)` inside its loop over lines. With 13
words this was free, because Python's `re` module keeps about 512 compiled
patterns. A words file of 1,412 rows overflows that cache, so each line
compiled every pattern again: 39.6 s for one 327-line spec, against 0.8 s
with each pattern compiled once. A short fixture never showed it.

## The rule

When a loop applies a list of patterns that a user can grow, compile each
pattern once, before the loop. Test with a list of more than 512 rows, and
put a time limit on that test.
