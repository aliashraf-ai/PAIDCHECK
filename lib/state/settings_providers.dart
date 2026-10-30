import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import 'data_providers.dart';
import 'platform_providers.dart';

/// App settings (PRD §11). Reads and writes go through the repository.
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() => ref.watch(settingsRepositoryProvider).load();

  Future<void> _refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> setMatching({
    required int ceilingPaisa,
    required int matchWindowMinutes,
    required int lookbackDays,
  }) async {
    await ref.read(settingsRepositoryProvider).setMatching(
          ceilingPaisa: ceilingPaisa,
          matchWindowMinutes: matchWindowMinutes,
          lookbackDays: lookbackDays,
        );
    await _refresh();
  }

  Future<void> setShopName(String name) async {
    await ref.read(settingsRepositoryProvider).setShopName(name);
    await _refresh();
  }

  Future<void> setLanguage(String code) async {
    await ref.read(settingsRepositoryProvider).setLanguage(code);
    await _refresh();
  }

  Future<void> setEnabledPackages(List<String> packages) async {
    await ref.read(settingsRepositoryProvider).setEnabledPackages(packages);
    await ref.read(nativePolicyProvider).setEnabledPackages(packages);
    await _refresh();
  }

  /// Records consent (PRD §10.2) and mirrors it to the native listener.
  Future<void> giveConsent() async {
    final now = ref.read(clockProvider).nowMillis();
    await ref.read(settingsRepositoryProvider).setConsentGivenAt(now);
    await ref.read(nativePolicyProvider).setConsent(true);
    await _refresh();
  }

  /// End of onboarding: records `ledger_start_at` (PRD §10.2).
  Future<void> completeOnboarding() async {
    await ref
        .read(settingsRepositoryProvider)
        .completeOnboarding(ref.read(clockProvider).nowMillis());
    await _refresh();
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
