import 'package:fa_exec_env/src/env/process_probe_io.dart';
import 'package:test/test.dart';

void main() {
  group('classifyShellSurvivors (pure)', () {
    // Real ps lstart strings (the classifier parses them for the window
    // check): 10:00 is old, 11:00 is in-window relative to a 10:59 spawn.
    const old = 'Mon Nov 16 10:00:00 2026';
    const fresh = 'Mon Nov 16 11:00:00 2026';
    final spawn = DateTime(2026, 11, 16, 10, 59, 0);

    test('ownGroup host: the group scan catches group members', () {
      final survivors = classifyShellSurvivors(
        childPid: 100,
        ownGroup: true,
        ourPgid: null,
        execStart: null,
        table: [
          (pid: 100, ppid: 1, pgid: 100, lstart: old, command: 'sh -c cmd'),
          (pid: 200, ppid: 1, pgid: 100, lstart: old, command: 'sleep 300'),
          (pid: 300, ppid: 1, pgid: 999, lstart: old, command: 'escaped'),
        ],
      );
      expect(survivors.map((s) => s.pid).toSet(), {200});
      expect(survivors.single.command, 'sleep 300');
    });

    test('non-ownGroup host: the orphan-window heuristic', () {
      final survivors = classifyShellSurvivors(
        childPid: 100,
        ownGroup: false,
        ourPgid: 100,
        execStart: spawn,
        table: [
          // Orphaned, in our group, started in-window: the survivor.
          (pid: 600, ppid: 1, pgid: 100, lstart: fresh, command: 'nohup-sleep'),
          // Pre-window kin: spawned long before this call.
          (pid: 700, ppid: 1, pgid: 100, lstart: old, command: 'harness-kin'),
          // Still parented by a live process: not an orphan.
          (pid: 800, ppid: 42, pgid: 100, lstart: fresh, command: 'parented'),
          // Escaped our group (own setsid): the documented residual gap.
          (pid: 900, ppid: 1, pgid: 999, lstart: fresh, command: 'daemon'),
          // The direct child is never a survivor of itself.
          (pid: 100, ppid: 1, pgid: 100, lstart: fresh, command: 'sh -c cmd'),
          // Unparseable start tag: cannot prove it is in-window.
          (pid: 950, ppid: 1, pgid: 100, lstart: 'garbage', command: 'odd'),
        ],
      );
      expect(survivors.map((s) => s.pid), [600]);
    });

    test('non-ownGroup host without a window or group matches nothing', () {
      final row = (pid: 600, ppid: 1, pgid: 100, lstart: fresh, command: 'x');
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: false,
          ourPgid: 100,
          execStart: null,
          table: [row],
        ),
        isEmpty,
      );
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: false,
          ourPgid: null,
          execStart: spawn,
          table: [row],
        ),
        isEmpty,
      );
    });

    test('a missing table adopts nothing', () {
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: true,
          ourPgid: null,
          execStart: null,
          table: null,
        ),
        isEmpty,
      );
    });
  });

  group('tryParseLstart', () {
    test('parses a padded single-digit day as local time', () {
      expect(
        tryParseLstart(' Fri Dec  4 12:17:31 2026'),
        DateTime(2026, 12, 4, 12, 17, 31),
      );
    });

    test('rejects an unknown month and a wrong shape', () {
      expect(tryParseLstart('Mon Foo 16 10:00:00 2026'), isNull);
      expect(tryParseLstart('not a date'), isNull);
    });
  });
}
