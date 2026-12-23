/// `ReasonComments`, as a plugin of its own reaches it through the public
/// library: a marker at the end of a line covers that line, one in the run of
/// own-line comments just above covers the line below, and one after code
/// covers nothing below it.
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:enspyr_lint_rules/enspyr_lint_rules.dart';
import 'package:test/test.dart';

void main() {
  final reasons = ReasonComments(RegExp(r'^//\s*refusal-ok:\s*\S'));

  /// Whether the marker covers the first occurrence of [needle] in [code].
  bool covers(String code, String needle) {
    final unit = parseString(content: code).unit;
    return reasons.covers(unit, code.indexOf(needle));
  }

  test('a marker at the end of the line covers it', () {
    expect(covers('var a = 1; // refusal-ok: why\n', 'a ='), isTrue);
  });

  test('a run of own-line comments covers the line below', () {
    const code =
        '// refusal-ok: a reason\n// that takes two lines\nvar a = 1;\n';
    expect(covers(code, 'a ='), isTrue);
  });

  test('a marker after code says nothing about the line below', () {
    const code = 'var a = 1; // refusal-ok: why\nvar b = 2;\n';
    expect(covers(code, 'b ='), isFalse);
  });

  test('a marker with no reason covers nothing', () {
    expect(covers('var a = 1; // refusal-ok:\n', 'a ='), isFalse);
  });

  test('the same lookup answers for a second unit', () {
    expect(covers('var a = 1; // refusal-ok: why\n', 'a ='), isTrue);
    expect(covers('var a = 1;\n', 'a ='), isFalse);
  });
}
