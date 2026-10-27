import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../kit/kit.dart';
import 'license_key_screen.dart';
import 'license_text.dart';
import 'paywall_screen.dart';

/// License (S5). Pro users see their plan and when it runs out; everyone
/// else is shown the screen that takes a license key.
class SubscriptionScreen extends ConsumerWidget {
  final int checks;
  final int problemsCaught;
  final int reusedStopped;

  const SubscriptionScreen({
    super.key,
    this.checks = 0,
    this.problemsCaught = 0,
    this.reusedStopped = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider).asData?.value;
    if (!(plan?.isPro ?? false)) {
      return PaywallScreen(
        onEnterKey: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LicenseKeyScreen()),
        ),
      );
    }
    final renewsText = describeLicense(plan).detail ?? 'Pro is on';

    Widget stat(String value, String label, Color color) => Expanded(
          child: AppCard(
            shadow: false,
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: AppText.h1.copyWith(color: color, fontWeight: FontWeight.w800)),
                Text(label, style: AppText.small.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        );

    return ScreenFrame(
      title: 'License',
      onBack: () => Navigator.of(context).maybePop(),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.ink900,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(LucideIcons.crown, size: 20, color: AppColors.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('PaidCheck Pro', style: AppText.h2.copyWith(color: Colors.white)),
                  ),
                  const StatusChip(
                    label: 'Active',
                    color: AppColors.verified,
                    tint: AppColors.verifiedTint,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Unlimited checks', style: AppText.body.copyWith(color: Colors.white)),
              const SizedBox(height: 6),
              Text(
                renewsText,
                style: AppText.small.copyWith(color: Colors.white.withValues(alpha: 0.6)),
              ),
            ],
          ),
        ),
        const GroupLabel('This month'),
        Row(
          children: [
            stat('$checks', 'Checks', AppColors.textPrimary),
            const SizedBox(width: 8),
            stat('$problemsCaught', 'Problems caught', AppColors.none),
            const SizedBox(width: 8),
            stat('$reusedStopped', 'Reused stopped', AppColors.used),
          ],
        ),
        const SizedBox(height: 12),
        const NoteBanner(
          'PaidCheck renews this license by itself when you are online. Thanks for supporting a solo developer.',
        ),
      ],
    );
  }
}
