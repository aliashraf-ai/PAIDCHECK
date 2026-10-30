/// Home cards: header, listening state and the big "Check a payment" card.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';

class HomeHeader extends StatelessWidget {
  final String shopName;
  final VoidCallback onBell;

  const HomeHeader({super.key, required this.shopName, required this.onBell});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.ink900,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(LucideIcons.receiptText, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shopName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
              Text(
                'Business phone',
                style: AppText.caption.copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
        ),
        RoundIconButton(icon: LucideIcons.bell, tooltip: 'Needs attention', onPressed: onBell),
      ],
    );
  }
}

class ListeningPill extends StatelessWidget {
  final int lastPaymentSeenAt;

  const ListeningPill({super.key, required this.lastPaymentSeenAt});

  @override
  Widget build(BuildContext context) {
    final text = lastPaymentSeenAt > 0
        ? 'Listening · last payment ${formatRelative(lastPaymentSeenAt)}'
        : 'Listening · no payments yet';
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: text,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.verifiedTint,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: AppColors.verified, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(text, style: AppText.smallMedium.copyWith(color: AppColors.verified)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotListeningCard extends StatelessWidget {
  final VoidCallback onFix;

  /// Access is still on in settings, but Android stopped the service and a
  /// rebind did not bring it back.
  final bool accessOn;

  const NotListeningCard({super.key, required this.onFix, required this.accessOn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.noneTint,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.triangleAlert, size: 20, color: AppColors.none),
              const SizedBox(width: 10),
              Expanded(child: Text("PaidCheck isn't listening", style: AppText.title)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            accessOn
                ? 'Android stopped PaidCheck from listening and it could not restart. '
                      'Open the settings, switch PaidCheck off and on again. New payments '
                      "aren't being recorded until then."
                : "Notification access was turned off, so new payments aren't being "
                      "recorded. Checks may wrongly say 'No payment found'.",
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: accessOn ? 'Open notification settings' : 'Turn access back on',
            onPressed: onFix,
          ),
        ],
      ),
    );
  }
}

class CheckCard extends StatelessWidget {
  final VoidCallback? onPickGallery;
  final bool disabled;

  const CheckCard({super.key, required this.onPickGallery, this.disabled = false});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.card + 4),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.ink700, AppColors.ink900],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x290E1525), offset: Offset(0, 8), blurRadius: 20),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(LucideIcons.scanLine, size: 22, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Check a payment', style: AppText.h2.copyWith(color: Colors.white)),
                      Text(
                        'Share the screenshot from WhatsApp',
                        style: AppText.small.copyWith(color: Colors.white.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppButton(
              label: 'Pick from gallery',
              icon: LucideIcons.image,
              kind: AppButtonKind.light,
              onPressed: onPickGallery,
            ),
          ],
        ),
      ),
    );
  }
}
