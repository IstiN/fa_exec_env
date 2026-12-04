/// Background-job delegation shared by the [ExecutionEnv] implementations
/// that wrap a swappable [Shell].
library;

import 'execution_env.dart';

/// Whether [shell] can run detached background jobs.
bool shellSupportsBackgroundJobs(Shell shell) {
  if (shell case final BackgroundShell bg) return bg.backgroundJobsSupported;
  return false;
}

/// Starts a background job on [shell], or fails cleanly when the shell has
/// no background capability.
Future<Result<ShellJob, ExecutionError>> startShellJobOn(
  Shell shell,
  String command, {
  required String id,
  required String logPath,
  ShellExecOptions? options,
}) {
  if (shell case final BackgroundShell bg) {
    return bg.startShellJob(
      command,
      id: id,
      logPath: logPath,
      options: options,
    );
  }
  // A swapped-in shell (e.g. the sandboxed WASM shell) without the
  // background capability: clean error, never a crash.
  return Future.value(
    const Err(
      ExecutionError(
        ExecutionErrorCode.shellUnavailable,
        'background shell jobs are not supported by this shell',
      ),
    ),
  );
}
