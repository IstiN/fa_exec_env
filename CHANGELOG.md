# Changelog

## Unreleased

- Scaffold: quality-gate chain (size/format/analyze/coverage/CRAP/jscpd)
  identical to flutter_agent_harness.
- Extracted the execution-environment foundation from flutter_agent_harness:
  `ExecutionEnv`, `MemoryExecutionEnv`, `CancelToken`, exceptions, job-log
  helpers, path helpers, and the `io.dart` `LocalExecutionEnv`/`LocalShell`.
- Synced with flutter_agent_harness `origin/main` (cb1c94b170): shell
  flavor detection, fd-limit probe, process start-time parsing
  (`process_lstart`), owner-marked survivor classification. Adds the `ffi`
  dependency (`fd_limit_io`).
