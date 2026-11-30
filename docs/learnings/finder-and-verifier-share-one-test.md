# A judgement-call claim needs the same test in the finder and the verifier

**Learned:** 2026-11-30 · **From:** /build smell-list

The reviewer was told what feature envy looks like, and the verifier was
not. The verifier rejected each envy claim on its own narrower idea: "a plain
function that reads only its argument has no home object to envy". The
reviewer's text alone could not fix that, because the verifier never sees
it.

## The rule

When a claim rests on judgement, such as a smell, write its test into both
`agents/reviewer.md` and `agents/finding-verifier.md`, in the same words. A
test in one agent only is a test that the other ignores. Then plant one clear
case and one near miss in the seeded repo, and read each verifier's `PATH`,
not only the count.
