# A seeded clean twin must be clean code, not only free of the planted pattern

**Learned:** 2026-11-30 · **From:** /build scale-lens, smell-list

The first scale-lens clean twin had no scale problem, but it got 6 real
findings: a per-worker request cache, no check on a negative refund, an
outside HTTP call the spec never asked for, a file the spec did not name, and
no tests. It met the scenario and failed the goal "a clean PR stays clean".
The smell-list fixture repeated it: a fee and a dead branch in planted code
drew correctness findings.

## The rule

Build a clean twin as shippable code: tests for each new function, a fixture
spec that names every file the branch changes and asks for each feature, one
schema that all the code agrees with, and no call to an outside service.
Run the fixture's own tests before the seeded run. A planted twin follows the
same rules, apart from the one pattern it plants.
