import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';

/// PaidCheck Pro paywall (S4). Price, period, auto-renewal and how to cancel
/// are all on screen (Play subscription disclosure, PRD 10.2 / 12.1).
class PaywallScreen extends StatelessWidget {
  /// True when opened because the free checks ran out.
  final bool limitReached;
  final VoidCallback onUpgrade;
  final VoidCallback onRestore;

  const PaywallScreen({
    super.key,
    required this.onUpgrade,
    required this.onRestore,
    this.limitReached = false,
  });

  static const _features = [
    'Unlimited screenshot checks',
    'See every payment',
    'Every order checked for reused or edited screenshots',
    'Staff-safe — no wallet access needed',
  ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      background: AppColors.surface,
      onBack: null,
      topBanner: null,
      note: 'Free checks reset every Monday',
      actions: [
        AppButton(label: 'Upgrade with Google Play', onPressed: onUpgrade),
        AppButton(label: 'Restore purchase', kind: AppButtonKind.ghost, onPressed: onRestore),
      ],
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: AppColors.subtle,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: AppSpacing.minTouch,
                height: AppSpacing.minTouch,
                child: Icon(LucideIcons.x, size: 20, semanticLabel: 'Close'),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(LucideIcons.crown, size: 28, color: AppColors.ink900),
        ),
        const SizedBox(height: 18),
        Text('PaidCheck Pro', style: AppText.display),
        const SizedBox(height: 8),
        Text(
          limitReached
              ? "You've used this week's 5 free checks. One fake order costs more than a month of Pro."
              : 'One fake order costs more than a month of Pro.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 22),
        for (final f in _features)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppColors.verifiedTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(LucideIcons.check, size: 13, color: AppColors.verified),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(f, style: AppText.bodyMedium)),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.goldTint,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Monthly', style: AppText.title),
                    Text(
                      'About Rs 33 a day',
                      style: AppText.small.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Text('Rs 1,000', style: AppText.h1.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Renews automatically every month until cancelled. Cancel anytime in Google Play.',
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}
