/// `dart:io`-backed implementations of the `fa_exec_env` boundary.
///
/// Import alongside `package:fa_exec_env/fa_exec_env.dart` on hosts that
/// have a real filesystem and process table (desktop, server, CLI).
library;

export 'src/env/bash_guard_io.dart';
export 'src/env/fd_limit_stub.dart'
    if (dart.library.ffi) 'src/env/fd_limit_io.dart';
export 'src/env/free_space_io.dart';
export 'src/env/io_execution_env.dart';
export 'src/env/shell_identity_io.dart';
