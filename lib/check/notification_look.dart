/// Tells a screenshot of a payment notification from a payment receipt.
///
/// The seller's own wallet notifications are what the listener reads; a screenshot of one
/// (the seller's own, or one someone forwards) is not proof that a buyer paid. A screenshot
/// whose text matches a shipped notification rule, credit or reject, is a notification.
library;

import '../core/rules_shape.dart';

class NotificationLook {
  final List<_Rule> _rules;

  NotificationLook._(this._rules);

  /// From decoded `notification_rules.json`. Rules that do not compile are skipped.
  factory NotificationLook.fromJson(Map<String, dynamic> json) {
    final rules = <_Rule>[];
    final packages = json['packages'];
    if (packages is Map) {
      for (final entry in packages.values) {
        final list = entry is Map ? entry['rules'] : null;
        if (list is! List) continue;
        for (final r in list.whereType<Map>()) {
          final pattern = r['pattern'];
          if (pattern is! String) continue;
          try {
            rules.add(_Rule(
              compileRulePattern(pattern),
              _words(r['must_contain_any']),
              _words(r['must_not_contain_any']),
            ));
          } catch (_) {}
        }
      }
    }
    return NotificationLook._(rules);
  }

  static List<String> _words(Object? v) =>
      v is List ? [for (final s in v) if (s is String) s.toLowerCase()] : const [];

  /// True when [text] (the screenshot's rows joined by spaces) reads like one of the notifications.
  bool matches(String text) {
    final lower = text.toLowerCase();
    return _rules.any((r) => r.matches(text, lower));
  }
}

class _Rule {
  final RegExp pattern;
  final List<String> mustContainAny;
  final List<String> mustNotContainAny;

  _Rule(this.pattern, this.mustContainAny, this.mustNotContainAny);

  bool matches(String text, String lower) {
    if (mustContainAny.isNotEmpty && !mustContainAny.any(lower.contains)) return false;
    if (mustNotContainAny.any(lower.contains)) return false;
    return pattern.hasMatch(text);
  }
}
