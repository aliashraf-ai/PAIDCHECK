import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';

/// Shown after Confirm order (§10.2 item 6).
class OrderConfirmedScreen extends StatelessWidget {
  final int amountPaisa;
  final String payerName;
  final String? orderNote;
  final int confirmedAt;
  final String? transactionId;
  final VoidCallback onNext;
  final VoidCallback onHome;

  const OrderConfirmedScreen({
    super.key,
    required this.amountPaisa,
    required this.payerName,
    required this.confirmedAt,
    required this.onNext,
    required this.onHome,
    this.orderNote,
    this.transactionId,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onHome();
      },
      child: ScreenFrame(
        background: AppColors.surface,
        actions: [
          AppButton(label: 'Check next screenshot', onPressed: onNext),
          AppButton(
            label: 'Back to home',
            kind: AppButtonKind.ghost,
            onPressed: onHome,
          ),
        ],
        children: [
          const SizedBox(height: 56),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Opacity(
                opacity: ((v - 0.8) / 0.2).clamp(0.0, 1.0),
                child: Transform.scale(scale: v, child: child),
              ),
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.verifiedTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.packageCheck,
                  size: 40,
                  color: AppColors.verified,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Order confirmed', textAlign: TextAlign.center, style: AppText.h1),
          const SizedBox(height: 8),
          Text(
            '${formatRs(amountPaisa)} from $payerName is linked to this order. '
            "This screenshot can't be used again.",
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                if (orderNote != null && orderNote!.isNotEmpty)
                  KvRow('Order note', orderNote!),
                KvRow('Confirmed', formatDayClock(confirmedAt)),
                if (transactionId != null)
                  KvRow('Transaction ID', transactionId!, mono: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
