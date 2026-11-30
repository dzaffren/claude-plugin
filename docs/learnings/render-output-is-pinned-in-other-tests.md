# The PR body render is pinned by tests that the plan did not name

**Learned:** 2026-11-30 · **From:** /build goal-check

The goal-check plan named `test-pr-body.sh` as the one test to change when
`pr_body.py render` gained a Scenarios part. Two more tests held the old body:
`test-decision-pr.sh` checks the `/ship` PR text word for word, and
`test-e2e-utf8-stdio.sh` compares the body with a saved file in
`fixtures/utf8-stdio/`. The full suite found them, not the plan.

## The rule

When a plan changes the output of a script or the text of a skill, grep the
tests for the script name and for the old sentences. Name each test that
matches in the plan's Changes table.
