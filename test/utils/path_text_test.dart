import 'package:fa_exec_env/fa_exec_env.dart';
import 'package:test/test.dart';

void main() {
  group('normalizeLexicalPath', () {
    test('collapses dot, duplicate-slash and trailing segments', () {
      expect(normalizeLexicalPath('/a//b/./c/'), '/a/b/c');
    });

    test('resolves .. lexically and never climbs above the root', () {
      expect(normalizeLexicalPath('/a/b/../c'), '/a/c');
      expect(normalizeLexicalPath('/a/../..'), '/');
    });
  });

  group('stripTrailingSlashes', () {
    test('strips redundant trailing slashes', () {
      expect(stripTrailingSlashes('/a/b///'), '/a/b');
    });

    test('keeps a lone root and bare names unchanged', () {
      expect(stripTrailingSlashes('/'), '/');
      expect(stripTrailingSlashes('name'), 'name');
    });
  });
}
