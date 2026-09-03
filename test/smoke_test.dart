import 'package:fa_exec_env/fa_exec_env.dart';
import 'package:test/test.dart';

void main() {
  test('scaffold smoke', () {
    // The real suite lands with the extraction from flutter_agent_harness.
    expect(scaffoldMarker(), 'fa_exec_env scaffold');
  });
}
