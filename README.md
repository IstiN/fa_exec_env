# fa_exec_env

fa execution-environment foundation: ExecutionEnv portability boundary, CancelToken, sealed exceptions (pure Dart core, io.dart entrypoint).

> **Status:** scaffold — the code is being extracted from
> [flutter_agent_harness](https://github.com/IstiN/flutter_agent_harness)
> (issue-tracked); this repo carries the full quality-gate chain from day
> one so the extraction PR lands on green rails.

## Quality gates

Every commit must pass (see `scripts/pre-commit`, CI `quality` job):

1. File size guard — no `.dart` file over 2800 lines
2. `dart format` (blocking)
3. `dart analyze` — zero issues
4. `dart test --coverage` — line coverage of `lib/` ≥ 80%
5. CRAP ratchet — `crap4dart.yaml`, threshold 12.0, only down
6. Duplication guard — jscpd over `lib/` < 1.0%
