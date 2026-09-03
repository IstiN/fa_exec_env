# AGENTS.md

Conventions for AI agents and contributors in this repository.

## What this is

`fa_exec_env` — the execution-environment foundation extracted from flutter_agent_harness: the `ExecutionEnv` portability boundary (FileSystem + Shell), `CancelToken`, and the sealed exception hierarchy. Everything in the harness compiles against these types.

## Hard rules

- **Pure Dart core.** No `dart:io`, no `package:flutter/*` in `lib/` —
  platform specifics live behind `lib/io.dart` (the same portability
  contract as flutter_agent_harness).
- **Quality gates** (identical to the harness): file size ≤ 2800 lines,
  `dart format`, `dart analyze` zero issues, tests green, coverage of
  `lib/` ≥ 80% (ratchet), CRAP ≤ 12.0 (ratchet — only down), jscpd
  duplication < 1.0%. Install the hook: `cp scripts/pre-commit
  .git/hooks/pre-commit`.
- **TDD for new code**: failing tests first; don't finish below the
  coverage ratchet.
- Tests mirror `lib/`; LLM-calling integration tests are tagged
  `integration` and excluded from the gate (`dart test --tags
  integration` runs them manually).
- Public API documented (`dart doc`) — pub.dev scores it.
- Commits in English, one logical change per commit.

## Publishing

pub.dev publishing is OWNER-side only (IstiN account): first publish is a
local `dart pub publish` by the owner/agent; after the package exists,
automated OIDC tag publishing gets configured (same model as
flutter_agent_harness). Contributors do NOT self-publish.
