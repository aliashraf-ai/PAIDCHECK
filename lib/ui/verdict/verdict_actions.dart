/// The buttons under a verdict (PRD §9.1 "UI actions", exact labels) and the bar
/// that holds them. There is no share or export action anywhere (PRD §10.2).
library;

import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';

// ───────── actions (PRD §9.1 "UI actions", exact labels) ─────────

List<Widget> verdictActions(VerdictScreenData data, ValueChanged<VerdictAction> onAction) {
  Widget primary(String label, VerdictAction a) =>
      AppButton(label: label, onPressed: () => onAction(a));
  Widget secondary(String label, VerdictAction a) =>
      AppButton(label: label, kind: AppButtonKind.secondary, onPressed: () => onAction(a));
  Widget ghost(String label, VerdictAction a) =>
      AppButton(label: label, kind: AppButtonKind.ghost, onPressed: () => onAction(a));
  Widget danger(String label, VerdictAction a) =>
      AppButton(label: label, kind: AppButtonKind.danger, onPressed: () => onAction(a));

  // Already linked (claimed): finish the order, or undo the link. Never "Link payment" again.
  if (data.linked) {
    return [
      data.holdDispatch
          ? primary('Owner: confirm in bank app', VerdictAction.ownerConfirmInBank)
          : primary('Confirm order', VerdictAction.confirmOrder),
      secondary('Unlink payment (order cancelled)', VerdictAction.unlinkPayment),
      ghost('Not now', VerdictAction.notNow),
    ];
  }

  switch (data.state) {
    case VerdictCode.verifiedMatch:
      return [
        primary('Confirm order', VerdictAction.confirmOrder),
        ghost('Not now', VerdictAction.notNow),
      ];
    case VerdictCode.likelyMatch:
      return data.holdDispatch
          ? [
              primary('Link payment & hold order', VerdictAction.linkAndHold),
              secondary('Owner: confirm in bank app', VerdictAction.ownerConfirmInBank),
            ]
          : [
              primary('Link payment to this order', VerdictAction.linkPayment),
              ghost('Not now', VerdictAction.notNow),
            ];
    case VerdictCode.multipleCandidates:
      return [
        primary('Check again', VerdictAction.checkAgain),
        secondary('Owner: pick the payment', VerdictAction.ownerPickPayment),
      ];
    case VerdictCode.receiptAlreadyFulfilled:
      return [
        danger('Reject screenshot', VerdictAction.rejectScreenshot),
        ghost('View original order', VerdictAction.viewOriginalOrder),
      ];
    case VerdictCode.conflictAlreadyClaimed:
      return [
        primary('Owner: choose an order', VerdictAction.ownerChooseOrder),
        ghost('Back to home', VerdictAction.backToHome),
      ];
    case VerdictCode.predatesLedger:
      return [
        primary('I checked — mark as used', VerdictAction.markUsed),
        ghost('Not now', VerdictAction.notNow),
      ];
    case VerdictCode.noPaymentFound:
      if (data.nameMissing) {
        return [
          primary('Owner: link this payment', VerdictAction.ownerLinkUnnamed),
          secondary('Check again', VerdictAction.checkAgain),
          danger('Reject screenshot', VerdictAction.rejectScreenshot),
        ];
      }
      return data.mismatch
          ? [
              danger('Reject screenshot', VerdictAction.rejectScreenshot),
              ghost('Back to home', VerdictAction.backToHome),
            ]
          : [
              primary('Check again', VerdictAction.checkAgain),
              danger('Reject screenshot', VerdictAction.rejectScreenshot),
            ];
  }
}

class VerdictActionBar extends StatelessWidget {
  final List<Widget> actions;
  final double bottomInset;

  const VerdictActionBar({super.key, required this.actions, required this.bottomInset});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 10 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            actions[i],
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              VerdictStyle.footer,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}
