import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import 'tokens.dart';

/// Fully rounded status pill. Meaning is carried by the label, colour only
/// reinforces it (§10.4).
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color tint;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    required this.tint,
    this.icon,
  });

  const StatusChip.neutral(this.label, {super.key, this.icon})
      : color = AppColors.textSecondary,
        tint = AppColors.subtle;

  /// Chip for a check's status (§6.2 → UI wording in §10.1).
  factory StatusChip.check(CheckStatus status, {Key? key}) {
    return switch (status) {
      CheckStatus.open => StatusChip(
          key: key,
          label: 'Waiting',
          color: AppColors.none,
          tint: AppColors.noneTint,
        ),
      CheckStatus.claimed => StatusChip(
          key: key,
          label: 'Linked',
          color: AppColors.likely,
          tint: AppColors.likelyTint,
        ),
      CheckStatus.fulfilled => StatusChip(
          key: key,
          label: 'Confirmed',
          color: AppColors.verified,
          tint: AppColors.verifiedTint,
        ),
      CheckStatus.frozen => StatusChip(
          key: key,
          label: 'On hold',
          color: AppColors.conflict,
          tint: AppColors.conflictTint,
        ),
      CheckStatus.rejected => StatusChip(
          key: key,
          label: 'Rejected',
          color: AppColors.used,
          tint: AppColors.usedTint,
        ),
    };
  }

  /// Chip for a payment's status (§6.1: Not linked / Linked / Confirmed).
  factory StatusChip.payment(PaymentStatus status, {Key? key}) {
    return switch (status) {
      PaymentStatus.unclaimed => StatusChip(
          key: key,
          label: 'Not linked',
          color: AppColors.textSecondary,
          tint: AppColors.subtle,
        ),
      PaymentStatus.claimed => StatusChip(
          key: key,
          label: 'Linked',
          color: AppColors.likely,
          tint: AppColors.likelyTint,
        ),
      PaymentStatus.fulfilled => StatusChip(
          key: key,
          label: 'Confirmed',
          color: AppColors.verified,
          tint: AppColors.verifiedTint,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(label, style: AppText.caption.copyWith(color: color)),
        ],
      ),
    );
  }
}
