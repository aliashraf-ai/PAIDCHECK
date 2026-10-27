import '../../state/providers.dart';
import '../kit/kit.dart';

/// Short words for the license, shared by Settings and the Pro screen.
({String label, String? detail}) describeLicense(PlanInfo? plan) {
  if (plan == null) return (label: 'Free', detail: null);
  final until = plan.proExpiresAt == null ? null : formatShortDate(plan.proExpiresAt!);
  return switch (plan.license) {
    LicenseStatus.active => (label: 'Pro', detail: until == null ? null : 'Valid until $until'),
    LicenseStatus.expired => (
        label: 'Expired',
        detail: 'Connect to the internet once to renew Pro.',
      ),
    LicenseStatus.revoked => (label: 'Revoked', detail: 'This license key was turned off.'),
    LicenseStatus.none => (label: 'Free', detail: null),
  };
}

String activationMessage(ActivationResult r) => switch (r) {
      ActivationResult.activated => 'Pro is on.',
      ActivationResult.invalidKey => "That key isn't right. Check it and try again.",
      ActivationResult.revoked => 'This key has been turned off. Ask the developer for a new one.',
      ActivationResult.boundElsewhere => 'This key is already used on another phone.',
      ActivationResult.rateLimited => 'Too many tries. Wait an hour and try again.',
      ActivationResult.offline => "Couldn't reach the license server. Check your internet and try again.",
    };
