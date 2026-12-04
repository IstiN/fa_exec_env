# fa_exec_env

fa execution-environment foundation: ExecutionEnv portability boundary, CancelToken, sealed exceptions (pure Dart core, io.dart entrypoint).

## Contents

- `package:fa_exec_env/fa_exec_env.dart` — pure Dart: `ExecutionEnv`
  (`FileSystem` + `Shell`), `MemoryExecutionEnv`, `CancelToken`, the sealed
  exception hierarchy, job-log ceiling/redaction, lexical path helpers.
- `package:fa_exec_env/io.dart` — `dart:io` implementations:
  `LocalExecutionEnv`, `LocalShell` (with background jobs and the
  bash-guard shims), `LocalFileSystem`.

Extracted from
[flutter_agent_harness](https://github.com/IstiN/flutter_agent_harness).

## Quality gates

Every commit must pass (see `scripts/pre-commit`, CI `quality` job):

1. File size guard — no `.dart` file over 2800 lines
2. `dart format` (blocking)
3. `dart analyze` — zero issues
4. `dart test --coverage` — line coverage of `lib/` ≥ 80%
5. CRAP ratchet — `crap4dart.yaml`, threshold 12.0, only down
6. Duplication guard — jscpd over `lib/` < 1.0%
