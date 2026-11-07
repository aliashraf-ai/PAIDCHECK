/// Home "Needs attention" rows and the free-checks line.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../kit/kit.dart';
import '../view_models.dart';

class AttentionRow extends StatelessWidget {
  final CheckView check;
  final VoidCallback onTap;

  const AttentionRow({super.key, required this.check, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (title, icon, color, tint) = switch ((check.status, check.verdict)) {
      (CheckStatus.frozen, _) || (_, VerdictCode.conflictAlreadyClaimed) => (
        'Two orders, one payment',
        LucideIcons.lock,
        AppColors.conflict,
        AppColors.conflictTint,
      ),
      (_, VerdictCode.multipleCandidates) => (
        '2 payments look the same',
        LucideIcons.layers,
        AppColors.multiple,
        AppColors.multipleTint,
      ),
      (CheckStatus.claimed, _) => (
        'Linked — not confirmed yet',
        LucideIcons.link,
        AppColors.likely,
        AppColors.likelyTint,
      ),
      (_, VerdictCode.verifiedMatch) => (
        'Payment found — confirm the order',
        LucideIcons.circleCheck,
        AppColors.verified,
        AppColors.verifiedTint,
      ),
      (_, VerdictCode.likelyMatch) => (
        'Transfer found — link it to the order',
        LucideIcons.link,
        AppColors.likely,
        AppColors.likelyTint,
      ),
      (_, VerdictCode.receiptAlreadyFulfilled) => (
        'Screenshot already used',
        LucideIcons.copy,
        AppColors.used,
        AppColors.usedTint,
      ),
      (_, VerdictCode.predatesLedger) => (
        "Couldn't check — verify by hand",
        LucideIcons.clock,
        AppColors.predates,
        AppColors.predatesTint,
      ),
      _ => ('Waiting for payment', LucideIcons.searchX, AppColors.none, AppColors.noneTint),
    };

    final who = displayName(check.name, fallback: 'Unknown sender');
    final amount = check.amountPaisa == null ? '' : ' · ${formatRs(check.amountPaisa!)}';

    return ListRow(
      onTap: onTap,
      lead: RowLead.icon(icon, color: color, tint: tint),
      title: title,
      subtitle: '$who$amount',
      trailing: StatusChip.check(check.status),
    );
  }
}

class PlanLine extends StatelessWidget {
  final PlanInfo plan;
  final VoidCallback onUpgrade;

  const PlanLine({super.key, required this.plan, required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${plan.freeChecksLeft} of ${plan.freeChecksTotal} free checks left this week',
              style: AppText.small.copyWith(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: onUpgrade,
            style: TextButton.styleFrom(
              minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
              foregroundColor: AppColors.ink900,
            ),
            child: Text(
              'Upgrade',
              style: AppText.smallMedium.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
