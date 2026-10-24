/// App-wide Riverpod providers shared by the UI.
library;

import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bridge/paidcheck_channel.dart';
import 'core/allowlist.dart';
import 'core/db/database.dart';
import 'core/pin_service.dart';
import 'ledger/inbox_ingestor.dart';

/// Database provider for Riverpod.
final databaseProvider = Provider<PaidCheckDatabase>((ref) {
  final db = PaidCheckDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final pinServiceProvider = Provider<PinService>((ref) => PinService());

final inboxIngestorProvider = Provider<InboxIngestor>((ref) {
  final ingestor = InboxIngestor(ref.watch(databaseProvider));
  ref.onDispose(ingestor.stopListening);
  return ingestor;
});

/// Ledger rows, newest first, kept live by drift.
final paymentsProvider = StreamProvider<List<LedgerPaymentRow>>((ref) {
  final db = ref.watch(databaseProvider);
  final q = db.select(db.ledgerPayments)
    ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]);
  return q.watch();
});

/// Screenshot checks, newest first.
final checksProvider = StreamProvider<List<ScreenshotCheckRow>>((ref) {
  final db = ref.watch(databaseProvider);
  final q = db.select(db.screenshotChecks)
    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
  return q.watch();
});

/// Matching + listening settings (PRD 11).
class AppSettings {
  final int ceilingPaisa;
  final int matchWindowMinutes;
  final int lookbackDays;
  final List<String> enabledPackages;
  final String shopName;
  final int ledgerStartAt;
  final bool onboardingComplete;
  final String language;

  const AppSettings({
    required this.ceilingPaisa,
    required this.matchWindowMinutes,
    required this.lookbackDays,
    required this.enabledPackages,
    required this.shopName,
    required this.ledgerStartAt,
    required this.onboardingComplete,
    required this.language,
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

  AppSettings copyWith({
    int? ceilingPaisa,
    int? matchWindowMinutes,
    int? lookbackDays,
    List<String>? enabledPackages,
    String? shopName,
    int? ledgerStartAt,
    bool? onboardingComplete,
    String? language,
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
      );
}

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final db = ref.watch(databaseProvider);
    const d = AppSettings.defaults;
    final pkgsRaw = await db.getSetting('enabled_packages');
    var pkgs = <String>[];
    if (pkgsRaw != null) {
      try {
        pkgs = (jsonDecode(pkgsRaw) as List).cast<String>();
      } catch (_) {}
    }
    return AppSettings(
      ceilingPaisa: await db.getSettingInt('ceiling_paisa', d.ceilingPaisa),
      matchWindowMinutes:
          await db.getSettingInt('match_window_minutes', d.matchWindowMinutes),
      lookbackDays: await db.getSettingInt('lookback_days', d.lookbackDays),
      enabledPackages: pkgs,
      shopName: await db.getSetting('shop_name') ?? d.shopName,
      ledgerStartAt: await db.getSettingInt('ledger_start_at', 0),
      onboardingComplete: await db.getSettingBool('onboarding_complete'),
      language: await db.getSetting('language') ?? d.language,
    );
  }

  Future<void> _put(String key, String value) async {
    await ref.read(databaseProvider).setSetting(key, value);
    ref.invalidateSelf();
    await future;
  }

  Future<void> setMatching({
    required int ceilingPaisa,
    required int matchWindowMinutes,
    required int lookbackDays,
  }) async {
    final db = ref.read(databaseProvider);
    await db.setSetting('ceiling_paisa', '$ceilingPaisa');
    await db.setSetting('match_window_minutes', '$matchWindowMinutes');
    await db.setSetting('lookback_days', '$lookbackDays');
    ref.invalidateSelf();
    await future;
  }

  Future<void> setShopName(String name) => _put('shop_name', name.trim());

  Future<void> setLanguage(String code) => _put('language', code);

  Future<void> setEnabledPackages(List<String> packages) async {
    await _put('enabled_packages', jsonEncode(packages));
    await PaidCheckBridge.setEnabledPackages(packages);
  }

  /// End of onboarding: records `ledger_start_at` (PRD 10.2).
  Future<void> completeOnboarding() async {
    final db = ref.read(databaseProvider);
    await db.setSetting(
      'ledger_start_at',
      '${DateTime.now().toUtc().millisecondsSinceEpoch}',
    );
    await _put('onboarding_complete', 'true');
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

final walletAppsProvider = FutureProvider<List<WalletApp>>((ref) => loadWalletApps());

/// Listener health for the Home pill (PRD 10.2).
class ListenerHealth {
  final bool enabled;
  final int lastPaymentSeenAt;

  const ListenerHealth({required this.enabled, required this.lastPaymentSeenAt});

  static const off = ListenerHealth(enabled: false, lastPaymentSeenAt: 0);
}

final listenerHealthProvider = FutureProvider.autoDispose<ListenerHealth>((
  ref,
) async {
  try {
    final s = await PaidCheckBridge.listenerStatus();
    return ListenerHealth(
      enabled: (s['enabled'] as bool?) ?? false,
      lastPaymentSeenAt: (s['last_payment_seen_at'] as num?)?.toInt() ?? 0,
    );
  } catch (_) {
    return ListenerHealth.off;
  }
});

/// What the plan gate says. Real values come from signed license tokens
/// (PRD 13, milestone M7); until then everyone is on the free plan.
class PlanInfo {
  final bool isPro;
  final int freeChecksLeft;
  final int freeChecksTotal;

  const PlanInfo({
    required this.isPro,
    required this.freeChecksLeft,
    this.freeChecksTotal = 5,
  });
}

final planProvider = FutureProvider<PlanInfo>((ref) async {
  // TODO(M7): replace with PlanGate backed by verified plan tokens.
  final db = ref.watch(databaseProvider);
  final used = await db.getSettingInt('free_checks_this_week', 0);
  return PlanInfo(isPro: false, freeChecksLeft: (5 - used).clamp(0, 5));
});

