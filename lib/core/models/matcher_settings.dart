/// User-tunable matching rules (§9.2, §11).
class MatcherSettings {
  /// Amount above which a composite match asks for a bank-app check (paisa).
  final int ceilingPaisa;

  /// Composite match window, each side of the receipt time (ms).
  final int windowMs;

  /// Receipts older than this ask for a bank-app check (ms).
  final int lookbackMs;

  const MatcherSettings({
    required this.ceilingPaisa,
    required this.windowMs,
    required this.lookbackMs,
  });

  /// Defaults from §11: Rs 5,000 limit, 15 minute window, 7 days.
  factory MatcherSettings.defaults() => const MatcherSettings(
        ceilingPaisa: 500000,
        windowMs: 15 * 60 * 1000,
        lookbackMs: 7 * 24 * 60 * 60 * 1000,
      );

  /// Builds from the UI units used in settings (rupees-as-paisa, minutes, days).
  factory MatcherSettings.fromUnits({
    required int ceilingPaisa,
    required int windowMinutes,
    required int lookbackDays,
  }) =>
      MatcherSettings(
        ceilingPaisa: ceilingPaisa,
        windowMs: windowMinutes * 60 * 1000,
        lookbackMs: lookbackDays * 24 * 60 * 60 * 1000,
      );
}
