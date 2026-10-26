/// Typed access to the key/value `settings` table (PRD §6.5, §11).
library;

import 'dart:convert';

import '../models/models.dart';
import 'database.dart';

/// drift implementation of [SettingsRepository].
class DriftSettingsRepository implements SettingsRepository {
  final PaidCheckDatabase _db;

  DriftSettingsRepository(this._db);

  static const kCeiling = 'ceiling_paisa';
  static const kWindow = 'match_window_minutes';
  static const kLookback = 'lookback_days';
  static const kPackages = 'enabled_packages';
  static const kShopName = 'shop_name';
  static const kLedgerStart = 'ledger_start_at';
  static const kOnboarding = 'onboarding_complete';
  static const kLanguage = 'language';
  static const kConsent = 'consent_given_at';

  @override
  Future<AppSettings> load() async {
    final rows = await _db.select(_db.settings).get();
    return _fromMap({for (final r in rows) r.key: r.value});
  }

  @override
  Stream<AppSettings> watch() => _db
      .select(_db.settings)
      .watch()
      .map((rows) => _fromMap({for (final r in rows) r.key: r.value}));

  @override
  Future<void> setMatching({
    required int ceilingPaisa,
    required int matchWindowMinutes,
    required int lookbackDays,
  }) =>
      _putAll({
        kCeiling: '$ceilingPaisa',
        kWindow: '$matchWindowMinutes',
        kLookback: '$lookbackDays',
      });

  @override
  Future<void> setShopName(String name) => _put(kShopName, name.trim());

  @override
  Future<void> setLanguage(String code) => _put(kLanguage, code);

  @override
  Future<void> setEnabledPackages(List<String> packages) =>
      _put(kPackages, jsonEncode(packages));

  @override
  Future<void> setConsentGivenAt(int at) => _put(kConsent, '$at');

  @override
  Future<void> completeOnboarding(int now) =>
      _putAll({kLedgerStart: '$now', kOnboarding: 'true'});

  @override
  Future<String?> getRaw(String key) async =>
      (await (_db.select(_db.settings)..where((t) => t.key.equals(key)))
              .getSingleOrNull())
          ?.value;

  Future<void> _put(String key, String value) =>
      _db.into(_db.settings).insertOnConflictUpdate(SettingRow(key: key, value: value));

  Future<void> _putAll(Map<String, String> values) => _db.transaction(() async {
        for (final e in values.entries) {
          await _put(e.key, e.value);
        }
      });

  AppSettings _fromMap(Map<String, String> m) {
    const d = AppSettings.defaults;
    int intOf(String k, int fallback) => int.tryParse(m[k] ?? '') ?? fallback;

    var packages = <String>[];
    try {
      packages = (jsonDecode(m[kPackages] ?? '[]') as List).whereType<String>().toList();
    } catch (_) {}

    return AppSettings(
      ceilingPaisa: intOf(kCeiling, d.ceilingPaisa),
      matchWindowMinutes: intOf(kWindow, d.matchWindowMinutes),
      lookbackDays: intOf(kLookback, d.lookbackDays),
      enabledPackages: packages,
      shopName: m[kShopName] ?? d.shopName,
      ledgerStartAt: intOf(kLedgerStart, 0),
      onboardingComplete: m[kOnboarding] == 'true',
      language: m[kLanguage] ?? d.language,
      consentGivenAt: int.tryParse(m[kConsent] ?? ''),
    ).sanitised();
  }
}
