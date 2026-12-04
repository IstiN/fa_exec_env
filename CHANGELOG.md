# Changelog

## Unreleased

- Scaffold: quality-gate chain (size/format/analyze/coverage/CRAP/jscpd)
  identical to flutter_agent_harness.
- Extracted the execution-environment foundation from flutter_agent_harness:
  `ExecutionEnv`, `MemoryExecutionEnv`, `CancelToken`, exceptions, job-log
  helpers, path helpers, and the `io.dart` `LocalExecutionEnv`/`LocalShell`.
- `pidStartSnapshot` collapses ps's padded single-digit-day whitespace so
  it byte-matches the process-table start tag.
