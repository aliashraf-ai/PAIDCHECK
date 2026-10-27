import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../billing/install_id.dart';
import '../billing/license_client.dart';
import '../billing/license_config.dart';
import '../billing/license_manager.dart';
import '../billing/plan_gate.dart';
import '../billing/plan_token.dart';
import '../billing/secret_store.dart';
import '../billing/secure_secret_store.dart';
import '../billing/trusted_clock.dart';
import 'data_providers.dart';
import 'ledger_providers.dart';

export '../billing/license_manager.dart' show ActivationResult, LicenseStatus;
export '../billing/plan_gate.dart' show PlanInfo;

final secretStoreProvider = Provider<SecretStore>((ref) => SecureSecretStore());

final trustedClockProvider = Provider<TrustedClock>((ref) {
  final clock = TrustedClock(ref.watch(clockProvider), ref.watch(secretStoreProvider));
  clock.load(); // until it loads, the device clock is used (never earlier than it)
  return clock;
});

final licenseManagerProvider = Provider<LicenseManager>((ref) {
  final store = ref.watch(secretStoreProvider);
  return LicenseManager(
    store: store,
    api: LicenseClient(licenseServerUrl),
    verifier: TokenVerifier.fromParts(licensePublicKeys, packageName: licensePackageName),
    install: InstallId(store),
    clock: ref.watch(trustedClockProvider),
  );
});

final planGateProvider = Provider<PlanGate>((ref) => PlanGate(
      license: ref.watch(licenseManagerProvider),
      usage: ref.watch(freeUsageRepositoryProvider),
      clock: ref.watch(trustedClockProvider),
    ));

/// What the plan gate says right now. Pro is on only while a signed license
/// token verifies on this phone (PRD 13).
final planProvider = FutureProvider<PlanInfo>((ref) async {
  // Newest times the app has seen feed the trusted clock (PRD 13.6).
  final clock = ref.watch(trustedClockProvider);
  final payments = ref.watch(paymentsProvider).asData?.value;
  if (payments != null && payments.isNotEmpty) clock.observe(payments.first.receivedAt);
  final checks = ref.watch(checksProvider).asData?.value;
  if (checks != null && checks.isNotEmpty) clock.observe(checks.first.createdAt);
  return ref.watch(planGateProvider).info();
});

/// Licence actions for the UI.
class PlanActions {
  final Ref _ref;

  PlanActions(this._ref);

  /// Silent daily refresh; call on start and on resume.
  Future<void> refreshSilently() async {
    await _ref.read(licenseManagerProvider).refreshIfDue();
    _ref.invalidate(planProvider);
  }

  Future<ActivationResult> activate(String key) async {
    final result = await _ref.read(licenseManagerProvider).activate(key);
    _ref.invalidate(planProvider);
    return result;
  }
}

final planActionsProvider = Provider<PlanActions>((ref) => PlanActions(ref));
