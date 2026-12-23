## 0.1.1

- `package:enspyr_lint_rules/enspyr_lint_rules.dart` also exports
  `ReasonComments`, the `// <marker>: <why>` lookup the rules use, so a
  plugin's own rules can take a marker of their own (`covers(node, offset)`).

## 0.1.0

- The general rules of is_lint_rules 0.1.11, published under their own
  name. `is_lint_rules` is now intersyntactic's checker and registers these
  rules too.
- `package:enspyr_lint_rules/enspyr_lint_rules.dart` exports `rules`, for a
  plugin that registers them beside its own.
