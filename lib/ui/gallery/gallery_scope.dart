/// Provider scope used by the debug galleries: sample data in, nothing real
/// out. No database, no real PIN, no listener, no data deletion.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/allowlist.dart';
import '../../core/models/models.dart';
import '../../core/pin_service.dart';
import '../../state/providers.dart';
import 'sample_data.dart';

/// Which variant of the app state a gallery entry shows.
class GalleryConfig {
  final bool pro;
  final bool listening;
  final bool emptyChecks;

  const GalleryConfig({
    this.pro = false,
    this.listening = true,
    this.emptyChecks = false,
  });
}

/// PIN that accepts 1234 and never touches secure storage.
class _GalleryPin extends PinService {
  @override
  Future<bool> get isSet async => true;
  @override
  Future<int> get length async => 4;
  @override
  Duration? get lockedFor => null;
  @override
  Future<PinResult> verify(String pin) async =>
      pin == '1234' ? PinResult.ok : PinResult.wrong;
  @override
  Future<void> setPin(String pin) async {}
  @override
  Future<void> clear() async {}
}

/// Settings held in memory only.
class _GallerySettings extends SettingsNotifier {
  AppSettings _s = AppSettings.defaults.copyWith(
    shopName: 'Sweet Crumbs',
    ledgerStartAt: DateTime(2026, 10, 18, 10, 2).toUtc().millisecondsSinceEpoch,
    enabledPackages: ['a', 'b', 'c', 'e'],
  );

  @override
  Future<AppSettings> build() async => _s;

  void _set(AppSettings s) {
    _s = s;
    state = AsyncData(s);
  }

  @override
  Future<void> setMatching({
    required int ceilingPaisa,
    required int matchWindowMinutes,
    required int lookbackDays,
  }) async =>
      _set(_s.copyWith(
        ceilingPaisa: ceilingPaisa,
        matchWindowMinutes: matchWindowMinutes,
        lookbackDays: lookbackDays,
      ));

  @override
  Future<void> setShopName(String name) async => _set(_s.copyWith(shopName: name));

  @override
  Future<void> setLanguage(String code) async => _set(_s.copyWith(language: code));

  @override
  Future<void> setEnabledPackages(List<String> packages) async =>
      _set(_s.copyWith(enabledPackages: packages));

  @override
  Future<void> giveConsent() async {}

  @override
  Future<void> completeOnboarding() async {}
}

class _NoopPrivacy implements PrivacyActions {
  @override
  Future<void> deleteAllData() async {}
}

/// Wraps a screen in sample-data providers.
class GalleryScope extends StatelessWidget {
  final GalleryConfig config;
  final Widget child;

  const GalleryScope({super.key, required this.config, required this.child});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        pinServiceProvider.overrideWithValue(_GalleryPin()),
        privacyActionsProvider.overrideWithValue(_NoopPrivacy()),
        settingsProvider.overrideWith(_GallerySettings.new),
        checksProvider.overrideWith(
          (ref) => Stream.value(config.emptyChecks ? const [] : Sample.checks()),
        ),
        paymentsProvider.overrideWith((ref) => Stream.value(Sample.payments())),
        planProvider.overrideWith(
          (ref) async => PlanInfo(isPro: config.pro, freeChecksLeft: 3),
        ),
        listenerHealthProvider.overrideWith(
          (ref) async => ListenerHealth(
            enabled: config.listening,
            lastPaymentSeenAt: DateTime.now()
                .subtract(Duration(minutes: config.listening ? 3 : 120))
                .toUtc()
                .millisecondsSinceEpoch,
          ),
        ),
        batteryOptimisedProvider.overrideWith((ref) async => true),
        walletAppsProvider.overrideWith(
          (ref) async => const [
            WalletApp(package: 'a', network: 'jazzcash', name: 'JazzCash', initials: 'JC', installed: true),
            WalletApp(package: 'b', network: 'easypaisa', name: 'Easypaisa', initials: 'EP', installed: true),
            WalletApp(package: 'c', network: 'sadapay', name: 'SadaPay', initials: 'SP', installed: true),
            WalletApp(package: 'd', network: 'nayapay', name: 'NayaPay', initials: 'NP', installed: true),
            WalletApp(package: 'e', network: 'bank_meezan', name: 'Meezan Bank', initials: 'MB', installed: true),
            WalletApp(package: 'f', network: 'bank_hbl', name: 'HBL Mobile', initials: 'HB', installed: false),
          ],
        ),
      ],
      child: child,
    );
  }
}
