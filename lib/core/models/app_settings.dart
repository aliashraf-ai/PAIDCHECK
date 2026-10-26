import 'matcher_settings.dart';

/// User and app settings (PRD §6.5, §11). Pure value object; persistence is
/// the settings repository's job.
class AppSettings {
  /// Allowed values from §11. Anything else on disk is replaced by the default.
  static const matchWindowChoices = [10, 15, 20, 30];
  static const lookbackChoices = [3, 7, 14, 30];
  static const maxCeilingPaisa = 100000000; // Rs 1,000,000
  static const languages = ['en', 'ur'];

  final int ceilingPaisa;
  final int matchWindowMinutes;
  final int lookbackDays;
  final List<String> enabledPackages;
  final String shopName;

  /// "PaidCheck set up" time (§10.2); 0 until onboarding finishes.
  final int ledgerStartAt;
  final bool onboardingComplete;
  final String language;

  /// When the owner agreed to the disclosure; null until they do.
  final int? consentGivenAt;

  const AppSettings({
    required this.ceilingPaisa,
    required this.matchWindowMinutes,
    required this.lookbackDays,
    required this.enabledPackages,
    required this.shopName,
    required this.ledgerStartAt,
    required this.onboardingComplete,
    required this.language,
    this.consentGivenAt,
  });

  static const defaults = AppSettings(
    ceilingPaisa: 500000,
    matchWindowMinutes: 15,
    lookbackDays: 7,
    enabledPackages: [],
    shopName: 'My shop',
    ledgerStartAt: 0,
    onboardingComplete: false,
    language: 'en',
  );

  /// Replaces out-of-range values with the §11 defaults, so a corrupted or
  /// hand-edited row can never make matching more permissive.
  AppSettings sanitised() => AppSettings(
        ceilingPaisa: ceilingPaisa < 0 || ceilingPaisa > maxCeilingPaisa
            ? defaults.ceilingPaisa
            : ceilingPaisa,
        matchWindowMinutes: matchWindowChoices.contains(matchWindowMinutes)
            ? matchWindowMinutes
            : defaults.matchWindowMinutes,
        lookbackDays: lookbackChoices.contains(lookbackDays)
            ? lookbackDays
            : defaults.lookbackDays,
        enabledPackages: enabledPackages,
        shopName: shopName.trim().isEmpty ? defaults.shopName : shopName.trim(),
        ledgerStartAt: ledgerStartAt < 0 ? 0 : ledgerStartAt,
        onboardingComplete: onboardingComplete,
        language: languages.contains(language) ? language : defaults.language,
        consentGivenAt: consentGivenAt,
      );

  MatcherSettings toMatcherSettings() => MatcherSettings.fromUnits(
        ceilingPaisa: ceilingPaisa,
        windowMinutes: matchWindowMinutes,
        lookbackDays: lookbackDays,
      );

  AppSettings copyWith({
    int? ceilingPaisa,
    int? matchWindowMinutes,
    int? lookbackDays,
    List<String>? enabledPackages,
    String? shopName,
    int? ledgerStartAt,
    bool? onboardingComplete,
    String? language,
    int? consentGivenAt,
  }) =>
      AppSettings(
        ceilingPaisa: ceilingPaisa ?? this.ceilingPaisa,
        matchWindowMinutes: matchWindowMinutes ?? this.matchWindowMinutes,
        lookbackDays: lookbackDays ?? this.lookbackDays,
        enabledPackages: enabledPackages ?? this.enabledPackages,
        shopName: shopName ?? this.shopName,
        ledgerStartAt: ledgerStartAt ?? this.ledgerStartAt,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
        language: language ?? this.language,
        consentGivenAt: consentGivenAt ?? this.consentGivenAt,
      );
}
