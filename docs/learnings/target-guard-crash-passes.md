# A crash in the target guard lets the command through

**Learned:** 2026-11-30 · **From:** /build target-host

`block-pentest-target.sh` exits 0 for any status from its Python checker
other than 0 or 2, so an uncaught exception, such as a `KeyError`, passes the
command. During the build, `off_host_flag` looked up `NET_VALUES[program]`
for `nc`, which has no entry. A test that expected `nc -z 127.0.0.1 5000` to
pass stayed green while the checker crashed.

## The rule

Test a new path through the target guard with a form that must be blocked,
such as `nc -z evil.example.com 80`. A crash then shows as a failed block. A
form that must pass proves nothing about a crash.
