/// fa execution-environment foundation: the `ExecutionEnv` portability
/// boundary (FileSystem + Shell), `CancelToken`, and the sealed exception
/// hierarchy.
///
/// Pure Dart — no `dart:io`. Platform-backed implementations live behind
/// `package:fa_exec_env/io.dart`.
library;

export 'src/cancel_token.dart';
export 'src/env/execution_env.dart';
export 'src/env/job_log_ceiling.dart';
export 'src/env/job_log_redaction.dart';
export 'src/env/memory_execution_env.dart';
export 'src/exceptions.dart';
export 'src/utils/path_text.dart';
