/// Per-verdict presentation: colour, icon and copy (PRD §9.1, exact text).
library;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import 'tokens.dart';

class VerdictStyle {
  final Color color;
  final Color tint;
  final IconData icon;
  final String title;
  final String subtitle;

  const VerdictStyle({
    required this.color,
    required this.tint,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  /// Footer shown on every verdict screen.
  static const footer = 'Based on payment notifications on this phone. If in doubt, confirm in your bank app.';

  /// [amount] fills the `{amount}` slot in verdict 3's subtitle, and
  /// [mismatch] / [holdDispatch] pick the variants of verdicts 7 and 2;
  /// [gap] is verdict 6 caused by a tracking gap rather than the setup date.
  /// [linked] is verdict 2 once the payment has been linked to the order.
  static VerdictStyle of(
    VerdictCode state, {
    String amount = 'Rs 0',
    bool mismatch = false,
    bool holdDispatch = false,
    bool gap = false,
    bool linked = false,
    bool nameMissing = false,
  }) {
    switch (state) {
      case VerdictCode.verifiedMatch:
        return const VerdictStyle(
          color: AppColors.verified,
          tint: AppColors.verifiedTint,
          icon: LucideIcons.check,
          title: 'Payment received',
          subtitle: 'This exact payment arrived on this phone. Go ahead with the order.',
        );
      case VerdictCode.likelyMatch:
        return VerdictStyle(
          color: AppColors.likely,
          tint: AppColors.likelyTint,
          icon: LucideIcons.link,
          title: 'Bank transfer matched',
          subtitle: holdDispatch
              ? 'Large amount — confirm it in your bank app before delivering'
              : linked
              ? "Matched by amount and the sender's full name. It is linked to this order."
              : "Matched by amount and the sender's full name. Link it to this order.",
        );
      case VerdictCode.multipleCandidates:
        return VerdictStyle(
          color: AppColors.multiple,
          tint: AppColors.multipleTint,
          icon: LucideIcons.layers,
          title: '2 payments look the same',
          subtitle: 'Both are $amount from the same name. Check your bank app to pick the right one.',
        );
      case VerdictCode.receiptAlreadyFulfilled:
        return const VerdictStyle(
          color: AppColors.used,
          tint: AppColors.usedTint,
          icon: LucideIcons.copy,
          title: 'Screenshot already used',
          subtitle: 'This payment was already used for another order. Ask the buyer for a new payment.',
        );
      case VerdictCode.conflictAlreadyClaimed:
        return const VerdictStyle(
          color: AppColors.conflict,
          tint: AppColors.conflictTint,
          icon: LucideIcons.lock,
          title: 'Two orders, one payment',
          subtitle: 'This payment is already linked to another order. Both are on hold until the owner decides.',
        );
      case VerdictCode.predatesLedger:
        if (gap) {
          return const VerdictStyle(
            color: AppColors.predates,
            tint: AppColors.predatesTint,
            icon: LucideIcons.history,
            title: "Can't be checked here",
            subtitle: "PaidCheck wasn't listening when this was sent, so it may have missed the payment. Look in your bank app.",
          );
        }
        return const VerdictStyle(
          color: AppColors.predates,
          tint: AppColors.predatesTint,
          icon: LucideIcons.history,
          title: 'Sent before setup',
          subtitle:
              "This payment is from before PaidCheck was set up, so it can't be checked here. Look in your bank app.",
        );
      case VerdictCode.noPaymentFound:
        if (nameMissing) {
          // Orange, never blue or green: nothing here says the sender matched.
          // The full sentence naming the payment is the first thing in the body (verdict_body.dart).
          return const VerdictStyle(
            color: AppColors.multiple,
            tint: AppColors.multipleTint,
            icon: LucideIcons.triangleAlert,
            title: 'Sender not shown',
            subtitle: 'Check it yourself first.',
          );
        }
        return mismatch
            ? const VerdictStyle(
                color: AppColors.none,
                tint: AppColors.noneTint,
                icon: LucideIcons.scale,
                title: "Amount doesn't match",
                subtitle: 'The payment is real, but the screenshot shows a different amount. Do not deliver.',
              )
            : const VerdictStyle(
                color: AppColors.none,
                tint: AppColors.noneTint,
                icon: LucideIcons.searchX,
                title: 'No payment found yet',
                subtitle: 'Nothing matching has arrived on this phone yet. Wait before delivering.',
              );
    }
  }
}
