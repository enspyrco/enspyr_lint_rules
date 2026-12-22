/// `no_int_or_double_test_on_untyped` finds `is int` on a value that could
/// be a double and `is double` on one that could be an int, as `is`, `is!`
/// or a typed pattern at any depth, and leaves values that can only be one
/// kind of number, or none, alone.
library;

import 'package:analyzer/error/error.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:enspyr_lint_rules/src/rules.dart';
import 'package:test/test.dart';

class _Check extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NoIntOrDoubleTestOnUntyped();
    super.setUp();
  }
}

void main() {
  late _Check t;
  setUp(() {
    t = _Check()..setUp();
  });
  tearDown(() => t.tearDown());

  /// A lint covering `snippet`, the first time it appears in `code`.
  final at = (String code, String snippet) =>
      t.lint(code.indexOf(snippet), snippet.length);

  group('reports', () {
    test('is int on Object?', () async {
      const code = 'bool f(Object? v) => v is int;\n';
      await t.assertDiagnostics(code, [at(code, 'v is int')]);
    });

    test('is! double on dynamic', () async {
      const code = 'bool f(dynamic v) => v is! double;\n';
      await t.assertDiagnostics(code, [at(code, 'v is! double')]);
    });

    test('is int? on Object', () async {
      const code = 'bool f(Object v) => v is int?;\n';
      await t.assertDiagnostics(code, [at(code, 'v is int?')]);
    });

    test('is int on a type parameter with no bound', () async {
      const code = 'bool f<T>(T v) => v is int;\n';
      await t.assertDiagnostics(code, [at(code, 'v is int')]);
    });

    test('an object pattern int()', () async {
      const code = '''
String f(Object? v) => switch (v) { int() => 'i', _ => 'o' };
''';
      await t.assertDiagnostics(code, [at(code, 'int()')]);
    });

    test('a declared variable pattern final double d', () async {
      const code = '''
double f(Object? v) => switch (v) { final double d => d, _ => 0 };
''';
      await t.assertDiagnostics(code, [at(code, 'final double d')]);
    });

    test('a wildcard pattern int _ in an if-case', () async {
      const code = '''
bool f(Object? v) { if (v case int _) return true; return false; }
''';
      await t.assertDiagnostics(code, [at(code, 'int _')]);
    });

    test('a pattern inside a list pattern on List<Object?>', () async {
      const code = '''
int f(List<Object?> l) => switch (l) { [int a] => a, _ => 0 };
''';
      await t.assertDiagnostics(code, [at(code, 'int a')]);
    });

    test('a pattern inside a map pattern on Map<String, Object?>', () async {
      const code = '''
int f(Map<String, Object?> m) => switch (m) { {'n': int n} => n, _ => 0 };
''';
      await t.assertDiagnostics(code, [at(code, 'int n')]);
    });

    test('is int on a typed num', () async {
      const code = 'bool f(num v) => v is int;\n';
      await t.assertDiagnostics(code, [at(code, 'v is int')]);
    });

    test('is double on a num?', () async {
      const code = 'bool f(num? v) => v is double;\n';
      await t.assertDiagnostics(code, [at(code, 'v is double')]);
    });

    test('is int on a type parameter bounded by num', () async {
      const code = 'bool f<T extends num>(T v) => v is int;\n';
      await t.assertDiagnostics(code, [at(code, 'v is int')]);
    });

    test('is double on a typed int', () async {
      const code = 'bool f(int v) => v is double;\n';
      await t.assertDiagnostics(code, [at(code, 'v is double')]);
    });

    test('object patterns int() and double() in a switch on num', () async {
      const code = '''
String f(num v) => switch (v) { int() => 'i', double() => 'd' };
''';
      await t.assertDiagnostics(code, [
        at(code, 'int()'),
        at(code, 'double()'),
      ]);
    });
  });

  group('does not report', () {
    test('is num on Object?', () async {
      await t.assertNoDiagnostics('bool f(Object? v) => v is num;\n');
    });

    test('is String on Object?', () async {
      await t.assertNoDiagnostics('bool f(Object? v) => v is String;\n');
    });

    test('is int on a typed int?', () async {
      await t.assertNoDiagnostics('bool f(int? v) => v is int;\n');
    });

    test('is double on a typed double?', () async {
      await t.assertNoDiagnostics('bool f(double? v) => v is double;\n');
    });

    test('is int on a List<Object?>, which holds no number', () async {
      await t.assertNoDiagnostics('bool f(List<Object?> v) => v is int;\n');
    });

    test('a pattern on a typed int field of a record', () async {
      await t.assertNoDiagnostics('''
int f((int, String) r) => switch (r) { (int a, _) => a };
''');
    });

    test('a value the analyzer could not resolve', () async {
      const code = 'bool f() => missing() is int;\n';
      final undefinedName = diagnosticCodeValues.firstWhere(
        (c) => c.lowerCaseName == 'undefined_unqualified_name_read',
      );
      await t.assertDiagnostics(code, [error(undefinedName, 12, 7)]);
    });

    test('a test with a reason on the line above', () async {
      await t.assertNoDiagnostics('''
bool f(Object? v) {
  // number-test-ok: the reader decides whole numbers here
  return v is int;
}
''');
    });

    test('a test with a reason at the end of its line', () async {
      await t.assertNoDiagnostics('''
bool f(Object? v) => v is int; // number-test-ok: the reader itself
''');
    });

    test('a two-line reason whose first line holds the marker', () async {
      await t.assertNoDiagnostics('''
bool f(Object? v) {
  // number-test-ok: the reader decides whole numbers here, and the web's
  // answer is the one it wants.
  return v is int;
}
''');
    });

    test(
      'a marker blank-line separated from the test does not cover it',
      () async {
        const code = '''
bool f(Object? v) {
  // number-test-ok: about something else

  return v is int;
}
''';
        await t.assertDiagnostics(code, [at(code, 'v is int')]);
      },
    );

    test('a marker covers only the first line of code below it', () async {
      const code = '''
bool f(Object? v, Object? w) {
  // number-test-ok: the reader decides whole numbers here
  final a = v is int;
  return a && w is int;
}
''';
      await t.assertDiagnostics(code, [at(code, 'w is int')]);
    });

    test(
      'a marker after code does not carry down a comment below it',
      () async {
        const code = '''
bool f(Object? v) {
  final a = v; // number-test-ok: the reader decides whole numbers here
  // and so on
  return a is int;
}
''';
        await t.assertDiagnostics(code, [at(code, 'a is int')]);
      },
    );

    test('a marker with no reason does not cover the test', () async {
      const code = '''
bool f(Object? v) {
  // number-test-ok:
  return v is int;
}
''';
      await t.assertDiagnostics(code, [at(code, 'v is int')]);
    });
  });
}
