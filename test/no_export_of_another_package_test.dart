/// `no_export_of_another_package` reports an export, or an export's
/// configuration, whose `package:` URI names a package other than the one
/// the library is in. The test library is `package:test/test.dart`.
library;

import 'package:analyzer/src/diagnostic/diagnostic.dart' as diag;
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:enspyr_lint_rules/src/rules.dart';
import 'package:test/test.dart';

class _Check extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NoExportOfAnotherPackage();
    newPackage('other').addFile('lib/other.dart', 'class A {}\n');
    newPackage('other').addFile('lib/io.dart', 'class A {}\n');
    super.setUp();
  }
}

void main() {
  late _Check t;
  setUp(() {
    t = _Check()..setUp();
  });
  tearDown(() => t.tearDown());

  /// The offset and length of [uri]'s string literal in [code].
  (int, int) literal(String code, String uri) =>
      (code.indexOf("'$uri'"), uri.length + 2);

  group('reports', () {
    test("an export of another package's library", () async {
      const code = "export 'package:other/other.dart';\n";
      final (at, n) = literal(code, 'package:other/other.dart');
      await t.assertDiagnostics(code, [t.lint(at, n)]);
    });

    test('with show or hide', () async {
      const code = '''
export 'package:other/other.dart' show A;
export 'package:other/io.dart' hide A;
''';
      final (a, an) = literal(code, 'package:other/other.dart');
      final (b, bn) = literal(code, 'package:other/io.dart');
      await t.assertDiagnostics(code, [t.lint(a, an), t.lint(b, bn)]);
    });

    test("a configuration's URI, when the default is this package's", () async {
      t.newFile('${t.testPackageLibPath}/stub.dart', 'class A {}\n');
      const code = '''
export 'stub.dart' if (dart.library.io) 'package:other/io.dart';
''';
      final (at, n) = literal(code, 'package:other/io.dart');
      await t.assertDiagnostics(code, [t.lint(at, n)]);
    });

    test('a dependency that does not resolve', () async {
      const code = "export 'package:missing/missing.dart';\n";
      final (at, n) = literal(code, 'package:missing/missing.dart');
      await t.assertDiagnostics(code, [
        error(diag.uriDoesNotExist, at, n),
        t.lint(at, n),
      ]);
    });
  });

  group('allows', () {
    test("a relative export of this package's file", () async {
      t.newFile('${t.testPackageLibPath}/src/b.dart', 'class B {}\n');
      await t.assertNoDiagnostics("export 'src/b.dart';\n");
    });

    test("a package: export of this package's file", () async {
      t.newFile('${t.testPackageLibPath}/src/b.dart', 'class B {}\n');
      await t.assertNoDiagnostics("export 'package:test/src/b.dart';\n");
    });

    test('an export of a dart: library', () async {
      await t.assertNoDiagnostics("export 'dart:async' show Future;\n");
    });

    test("an import of another package's library", () async {
      await t.assertNoDiagnostics('''
import 'package:other/other.dart';

A a() => A();
''');
    });
  });
}
