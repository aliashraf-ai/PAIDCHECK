import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/paidcheck_channel.dart';
import 'data_providers.dart';
import 'platform_providers.dart';
import 'settings_providers.dart';

/// "Delete all PaidCheck data" (PRD §6.8): both databases' contents, plan
/// tokens aside, the PIN, and consent. Afterwards settings read as defaults,
/// so the app returns to onboarding.
abstract interface class PrivacyActions {
  Future<void> deleteAllData();
}

class DefaultPrivacyActions implements PrivacyActions {
  final Ref _ref;

  DefaultPrivacyActions(this._ref);

  @override
  Future<void> deleteAllData() async {
    // Stop the listener reading first, then delete.
    await PaidCheckBridge.setConsent(false);
    await _ref.read(lifecycleRepositoryProvider).deleteAll();
    await _ref.read(pinServiceProvider).clear();
    _ref.invalidate(settingsProvider);
  }
}

final privacyActionsProvider =
    Provider<PrivacyActions>((ref) => DefaultPrivacyActions(ref));
