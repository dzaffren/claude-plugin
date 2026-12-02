# A new secret pattern matches the code and tests that hold it

**Learned:** 2026-12-02 · **From:** /build secret-shapes

The new unquoted and URL-password rules ran on the build's own staged diff and
blocked it twice. A variable named `url_password` held a regex that the old
quoted rule read as a quoted password. A test line `secret: s3cr3t...` was a
whole unquoted secret. Nothing was wrong with the patterns: the diff held the
shapes they look for.

## The rule

Before the first commit of a scan change, run the new scan on its own staged
diff: `git add` the files, then feed the script a `git commit` payload with
`cwd` set to the repo. Name a variable that holds a pattern with none of the
key words (`url_login`, not `url_password`), and join each test key from two
strings.
