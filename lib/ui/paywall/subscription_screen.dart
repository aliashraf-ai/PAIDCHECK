import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../kit/kit.dart';
import 'paywall_screen.dart';

/// Subscription (S5). Pro users see their plan; free users are shown the
/// paywall instead of an empty plan card.
class SubscriptionScreen extends ConsumerWidget {
  final VoidCallback onUpgrade;
  final VoidCallback onRestore;

  /// Plan facts come from the verified license once billing lands (M7).
  final String renewsText;
  final int checks;
  final int problemsCaught;
  final int reusedStopped;

  const SubscriptionScreen({
    super.key,
    required this.onUpgrade,
    required this.onRestore,
    this.renewsText = 'Renews monthly · Rs 1,000 / month',
    this.checks = 0,
    this.problemsCaught = 0,
    this.reusedStopped = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPro = ref.watch(planProvider).asData?.value.isPro ?? false;
    if (!isPro) {
      return PaywallScreen(onUpgrade: onUpgrade, onRestore: onRestore);
    }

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
      title: 'Subscription',
      onBack: () => Navigator.of(context).maybePop(),
      actions: [
        AppButton(
          label: 'Manage in Google Play',
          kind: AppButtonKind.secondary,
          onPressed: onUpgrade,
        ),
        AppButton(label: 'Restore purchase', kind: AppButtonKind.ghost, onPressed: onRestore),
      ],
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
          'Rs 1,000 a month is less than one bad order. Thanks for supporting a solo developer.',
        ),
      ],
    );
  }
}
