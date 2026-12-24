import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';
import 'history_screen.dart' show checkLead;
import 'investigation_screen.dart';

/// Check #N (L2): verdict, details and what happened when.
class CheckDetailScreen extends StatelessWidget {
  final CheckView check;

  /// Owner-only: release a linked payment when the order is cancelled (§9.4).
  final VoidCallback? onUnlink;

  const CheckDetailScreen({super.key, required this.check, this.onUnlink});

  @override
  Widget build(BuildContext context) {
    final style = VerdictStyle.of(
      check.verdict,
      amount: formatRs(check.amountPaisa ?? 0),
      mismatch: check.reason == VerdictReason.tidAmountMismatch,
      gap: check.reason == VerdictReason.trackingGap,
      nameMissing: check.reason == VerdictReason.senderNameMissing,
    );
    final lead = checkLead(check);

    final headline = check.markedUsed ? 'Marked used' : style.title;
    final sub = switch (check.status) {
      CheckStatus.fulfilled when check.markedUsed =>
        'Marked used ${formatDayClock(check.evaluatedAt).toLowerCase()}',
      CheckStatus.fulfilled =>
        'Order confirmed ${formatDayClock(check.evaluatedAt).toLowerCase()}',
      CheckStatus.claimed => 'Payment linked — order not confirmed yet',
      CheckStatus.frozen => 'On hold until the owner decides',
      CheckStatus.rejected => 'Screenshot rejected',
      CheckStatus.open => 'Waiting for a matching payment',
    };

    final events = <(String, int, Color)>[
      ('Screenshot checked', check.createdAt, AppColors.textTertiary),
      (style.title, check.createdAt, style.color),
      if (check.status == CheckStatus.fulfilled && !check.markedUsed)
        ('Order confirmed · screenshot locked', check.evaluatedAt, AppColors.verified),
      if (check.status == CheckStatus.fulfilled && check.markedUsed)
        ('Marked as used', check.evaluatedAt, AppColors.predates),
      if (check.status == CheckStatus.rejected)
        ('Screenshot rejected', check.evaluatedAt, AppColors.used),
    ];

    return ScreenFrame(
      title: 'Check #${check.id}',
      onBack: () => Navigator.of(context).maybePop(),
      actions: [
        if (check.status == CheckStatus.open)
          AppButton(
            label: 'Investigate with agent',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => InvestigationScreen(checkId: check.id))),
          ),
        if (check.status == CheckStatus.claimed && onUnlink != null)
          AppButton(
            label: 'Unlink payment (order cancelled)',
            kind: AppButtonKind.secondary,
            onPressed: onUnlink,
          ),
      ],
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: lead.tint,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: lead.color, shape: BoxShape.circle),
                child: Icon(lead.icon, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(headline, style: AppText.title),
                    Text(
                      sub,
                      style: AppText.small.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PaymentCard(
          eyebrow: 'Payment',
          rows: [
            if (check.amountPaisa != null) KvRow('Amount', formatRs(check.amountPaisa!)),
            KvRow('From', displayName(check.name)),
            if (check.network != null) KvRow('Wallet', networkLabel(check.network!)),
            KvRow('Transaction ID', check.tid ?? '—', mono: true),
            if (check.orderNote != null) KvRow('Order note', check.orderNote!),
            KvRow('Fields edited', check.edited ? 'Yes' : 'No'),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Overline('Activity'),
              const SizedBox(height: 10),
              for (final e in events)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: e.$3, shape: BoxShape.circle),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(e.$1, style: AppText.small)),
                      const SizedBox(width: 12),
                      Text(
                        formatClock(e.$2),
                        style: AppText.small.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (check.edited) ...[
          const SizedBox(height: 12),
          const NoteBanner(
            'Some details were typed in by hand after the scan.',
            icon: LucideIcons.pencil,
          ),
        ],
      ],
    );
  }
}
