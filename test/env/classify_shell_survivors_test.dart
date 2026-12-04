import 'package:fa_exec_env/src/env/process_probe_io.dart';
import 'package:test/test.dart';

void main() {
  group('classifyShellSurvivors (pure)', () {
    // Real ps lstart strings (the classifier parses them for the window
    // check): 10:00 is old, 11:00 is in-window relative to a 10:59 spawn.
    final old = _lstartOf(DateTime(2026, 11, 16, 10, 0, 0));
    final fresh = _lstartOf(DateTime(2026, 11, 16, 11, 0, 0));
    final spawn = DateTime(2026, 11, 16, 10, 59, 0);

    test(
      'ownGroup host: the authoritative group scan catches group members',
      () {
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
        final pids = survivors.map((s) => s.pid).toSet();
        expect(pids, {200}, reason: 'child excluded; 300 left the group');
        expect(survivors.single.command, 'sleep 300');
      },
    );

    test('non-ownGroup host: the bounded, marker-gated orphan window '
        '(macOS shape)', () {
      final marker = shellCommandOwnerMarker(50);
      expect(marker, 'fa_sh_cmd_50_');
      final wrapper = 'sh -c . \$1 sh /T/${marker}AbC/cmd.sh';
      final survivors = classifyShellSurvivors(
        childPid: 100,
        ownGroup: false,
        ourPgid: 50,
        execStart: spawn,
        execEnd: spawn.add(const Duration(minutes: 2)),
        ownerMarker: marker,
        table: [
          // The instant-& catch: orphaned, in our group, started in-window
          // AND still carrying this harness's wrapper argv.
          (pid: 600, ppid: 1, pgid: 50, lstart: fresh, command: wrapper),
          // Pre-window kin: in our group, orphaned — but it spawned long
          // before this call: not this call's survivor.
          (pid: 700, ppid: 1, pgid: 50, lstart: old, command: wrapper),
          // Still parented by a live process outside the dead subtree and
          // wearing no tag of ours — not ours (gh-2413: the chain is the
          // proof, and this one leads away from us).
          (pid: 800, ppid: 42, pgid: 50, lstart: fresh, command: 'x'),
          // Escaped our group entirely (its own setsid): the documented
          // residual gap — invisible.
          (pid: 900, ppid: 1, pgid: 999, lstart: fresh, command: wrapper),
          // The direct child: never named a survivor of itself.
          (pid: 100, ppid: 1, pgid: 50, lstart: fresh, command: wrapper),
        ],
      );
      expect(survivors.map((s) => s.pid), {600});
      expect(survivors.single.command, wrapper);
    });

    test('gh-2413 (a): a peer session\'s orphan in the shared pgid is never '
        'adopted — only a row carrying THIS harness\'s marker is', () {
      final survivors = classifyShellSurvivors(
        childPid: 100,
        ownGroup: false,
        ourPgid: 50,
        execStart: spawn,
        execEnd: spawn.add(const Duration(minutes: 2)),
        ownerMarker: shellCommandOwnerMarker(50),
        table: [
          // The reported incident: a hook backstop another session
          // launched, orphaned inside our call's window, in OUR group.
          (
            pid: 600,
            ppid: 1,
            pgid: 50,
            lstart: fresh,
            command: 'dispatch_and_watch.sh --dw-orphan-backstop x.yml',
          ),
          // A detached program this call itself launched: its own argv,
          // no marker — unprovable on this host, left alone.
          (pid: 610, ppid: 1, pgid: 50, lstart: fresh, command: 'sleep 9'),
          // A PEER harness's wrapper (its pid in the tag): foreign.
          (
            pid: 620,
            ppid: 1,
            pgid: 50,
            lstart: fresh,
            command: 'sh -c . \$1 sh /T/fa_sh_cmd_51_Zz/cmd.sh',
          ),
          // Ours: a backgrounded subshell still wearing our wrapper…
          (
            pid: 630,
            ppid: 1,
            pgid: 50,
            lstart: fresh,
            command: 'sh -c . \$1 sh /T/fa_sh_cmd_50_Ab/cmd.sh',
          ),
          // …and the work under it: its own argv, no tag — ours because
          // the ppid chain (631 → 630) reaches our wrapper.
          (pid: 631, ppid: 630, pgid: 50, lstart: fresh, command: 'sleep 9'),
          // The same shape under the PEER's wrapper (621 → 620): foreign.
          (pid: 621, ppid: 620, pgid: 50, lstart: fresh, command: 'sleep 9'),
        ],
      );
      expect(survivors.map((s) => s.pid), {630, 631});
    });

    test('gh-2413: the ancestry walk stops at init, at a missing row, and at '
        'a table cycle', () {
      const marker = 'fa_sh_cmd_50_';
      final tagged = (
        pid: 10,
        ppid: 1,
        pgid: 50,
        lstart: fresh,
        command: 'sh -c . \$1 sh /T/fa_sh_cmd_50_Ab/cmd.sh',
      );
      final orphan = (
        pid: 11,
        ppid: 1,
        pgid: 50,
        lstart: fresh,
        command: 'sleep 9',
      );
      final byPid = {tagged.pid: tagged};
      // childPid 9 = the completed call's (dead, reaped) wrapper pid.
      bool owned(ProcessDetailRow r, {int childPid = 9}) =>
          ownedByCall(r, byPid, childPid, marker);
      expect(owned(tagged), isTrue);
      // Chain to init without a tag.
      expect(owned(orphan), isFalse);
      // Parent missing from the table.
      final stray = (
        pid: 12,
        ppid: 99,
        pgid: 50,
        lstart: fresh,
        command: 'sleep 9',
      );
      expect(owned(stray), isFalse);
      // A cycle (a recycled pid mid-walk) terminates — false, never hangs.
      final cyc = <int, ProcessDetailRow>{
        20: (pid: 20, ppid: 21, pgid: 50, lstart: fresh, command: 'a'),
        21: (pid: 21, ppid: 20, pgid: 50, lstart: fresh, command: 'b'),
      };
      expect(ownedByCall(cyc[20]!, cyc, 9, marker), isFalse);
      // Grandchildren under the tag.
      final tree = {
        ...byPid,
        orphan.pid: orphan,
        stray.pid: (pid: 12, ppid: 10, pgid: 50, lstart: fresh, command: 'c'),
        13: (pid: 13, ppid: 12, pgid: 50, lstart: fresh, command: 'd'),
      };
      expect(ownedByCall(tree[12]!, tree, 9, marker), isTrue);
      expect(ownedByCall(tree[13]!, tree, 9, marker), isTrue);
    });

    test('gh-2413: a LIVE sibling job\'s subtree is never a survivor of the '
        'completed call (same harness marker)', () {
      // The harness (pid 50) runs two jobs: call A (pid 101, just exited)
      // and job B (wrapper 200 alive, child 201 = `sleep 4`). B wears the
      // same harness marker — ownership of the HARNESS is not ownership of
      // the CALL: a settled job must never adopt its running sibling.
      final marker = shellCommandOwnerMarker(50);
      final wrapper = 'sh -c . \$1 sh /T/${marker}Ab/cmd.sh';
      final table = [
        (pid: 50, ppid: 1, pgid: 50, lstart: old, command: 'dart fa'),
        (pid: 200, ppid: 50, pgid: 50, lstart: fresh, command: wrapper),
        (pid: 201, ppid: 200, pgid: 50, lstart: fresh, command: 'sleep 4'),
        // A's own leftover: an orphaned tagged subshell and its work.
        (pid: 300, ppid: 1, pgid: 50, lstart: fresh, command: wrapper),
        (pid: 301, ppid: 300, pgid: 50, lstart: fresh, command: 'sleep 8'),
        // A child the snapshot still shows under A's dead wrapper.
        (pid: 302, ppid: 101, pgid: 50, lstart: fresh, command: 'sleep 7'),
      ];
      print(
        'DBG row300=${ownedByCall(table[3], {for (final r in table) r.pid: r}, 101, marker)} row302=${ownedByCall(table[5], {for (final r in table) r.pid: r}, 101, marker)} win=${spawn.millisecondsSinceEpoch}..${spawn.add(const Duration(seconds: 2)).millisecondsSinceEpoch} started=${tryParseLstart(fresh)?.millisecondsSinceEpoch}',
      );
      final survivors = classifyShellSurvivors(
        childPid: 101,
        ownGroup: false,
        ourPgid: 50,
        execStart: spawn,
        execEnd: spawn.add(const Duration(minutes: 2)),
        ownerMarker: marker,
        table: table,
      );
      expect(survivors.map((s) => s.pid).toSet(), {300, 301, 302});
      final byPid = {for (final r in table) r.pid: r};
      expect(
        ownedByCall(table[2], byPid, 101, marker),
        isFalse,
        reason: "job B's sleep is B's, not A's",
      );
      expect(ownedByCall(table[1], byPid, 101, marker), isFalse);
    });

    test('gh-2413 (a): the upper bound — a process started after the call '
        'ended is never its survivor', () {
      final marker = shellCommandOwnerMarker(50);
      final inWindow = _lstartOf(DateTime(2026, 11, 16, 10, 59, 20));
      final after = _lstartOf(DateTime(2026, 11, 16, 11, 0, 30));
      final wrapper = 'sh -c . \$1 sh /T/${marker}Ab/cmd.sh';
      final survivors = classifyShellSurvivors(
        childPid: 100,
        ownGroup: false,
        ourPgid: 50,
        execStart: spawn,
        execEnd: DateTime(2026, 11, 16, 11, 0, 0),
        ownerMarker: marker,
        table: [
          (pid: 600, ppid: 1, pgid: 50, lstart: inWindow, command: wrapper),
          (pid: 601, ppid: 1, pgid: 50, lstart: after, command: wrapper),
        ],
      );
      expect(survivors.map((s) => s.pid), {600});
      // Without a bound the later orphan would have been adopted too.
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: false,
          ourPgid: 50,
          execStart: spawn,
          ownerMarker: marker,
          table: [
            (pid: 601, ppid: 1, pgid: 50, lstart: after, command: wrapper),
          ],
        ).map((s) => s.pid),
        {601},
        reason: 'execEnd stays optional for ownGroup-style callers',
      );
    });

    test('gh-2513: the window-end grain — a whole-second lstart in the '
        'exit second classifies even against a mid-second execEnd', () {
      // ps lstart has whole-second resolution while _execEnd is stamped at
      // full millisecond precision at exit observation (io_execution_env).
      // A survivor ps-reports as started in the exit second must still
      // classify (its truncated start never exceeds the full-precision
      // end); the FIRST whole second AFTER the observed exit must not —
      // the exact shape the gh-2513 hostile-env flake swung on when the
      // exit→scan gap crossed a second boundary.
      final marker = shellCommandOwnerMarker(50);
      final wrapper = 'sh -c . \$1 sh /T/${marker}Ab/cmd.sh';
      final exitSecond = _lstartOf(DateTime(2026, 11, 16, 11, 0, 0, 0));
      final nextSecond = _lstartOf(DateTime(2026, 11, 16, 11, 0, 1, 0));
      final survivors = classifyShellSurvivors(
        childPid: 100,
        ownGroup: false,
        ourPgid: 50,
        execStart: spawn,
        execEnd: DateTime(
          2026,
          11,
          16,
          11,
          0,
          0,
          0,
          950, // observed exit mid-second: 11:00:00.950
        ),
        ownerMarker: marker,
        table: [
          (pid: 600, ppid: 1, pgid: 50, lstart: exitSecond, command: wrapper),
          (pid: 601, ppid: 1, pgid: 50, lstart: nextSecond, command: wrapper),
        ],
      );
      expect(survivors.map((s) => s.pid), {600});
    });

    test('gh-2413: no owner marker (harness pid unknown) adopts nothing '
        'on the window alone; the ownGroup scan needs no marker', () {
      final row = (
        pid: 600,
        ppid: 1,
        pgid: 50,
        lstart: fresh,
        command: 'sh -c . \$1 sh /T/fa_sh_cmd_50_Ab/cmd.sh',
      );
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: false,
          ourPgid: 50,
          execStart: spawn,
          table: [row],
        ),
        isEmpty,
      );
      // The authoritative ownGroup scan is unaffected by the marker rule.
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: true,
          ourPgid: 50,
          execStart: spawn,
          table: [
            (pid: 600, ppid: 1, pgid: 100, lstart: fresh, command: 'sleep 9'),
          ],
        ).map((s) => s.pid),
        {600},
      );
    });

    test('a missing or unparseable table adopts nothing (AC7 shape)', () {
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
      expect(
        classifyShellSurvivors(
          childPid: 100,
          ownGroup: false,
          ourPgid: 100,
          execStart: DateTime.now(),
          table: null,
        ),
        isEmpty,
      );
    });
  });
}

/// Renders a local DateTime the way `ps -o lstart=` prints it (the test
/// fixtures reuse the real format so [tryParseLstart] round-trips).
String _lstartOf(DateTime at) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  String two(int v) => v.toString().padLeft(2, '0');
  return '${days[at.weekday - 1]} ${months[at.month - 1]} ${at.day} '
      '${two(at.hour)}:${two(at.minute)}:${two(at.second)} ${at.year}';
}
