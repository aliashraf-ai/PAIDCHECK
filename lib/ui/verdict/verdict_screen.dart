import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../matcher/verdict.dart';
import '../kit/kit.dart';
import '../view_models.dart';

/// One screen for all seven verdicts (+ variants). Copy comes from
/// [VerdictStyle] and PRD §9.1; this widget only lays it out and reports
/// which button was pressed.
class VerdictScreen extends StatelessWidget {
  final VerdictScreenData data;
  final ValueChanged<VerdictAction> onAction;

  const VerdictScreen({super.key, required this.data, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final style = VerdictStyle.of(
      data.state,
      amount: formatRs(data.amountPaisa),
      mismatch: data.mismatch,
      holdDispatch: data.holdDispatch,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onAction(VerdictAction.notNow);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: AppColors.canvas,
          body: Column(
            children: [
              VerdictHero(
                style: style,
                caption: 'Check #${data.checkId} · ${formatClock(data.checkedAt)}',
                onClose: () => onAction(VerdictAction.notNow),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    16,
                    AppSpacing.screen,
                    16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _body(style),
                  ),
                ),
              ),
              _Actions(
                actions: _actions(),
                bottomInset: MediaQuery.paddingOf(context).bottom,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────── body ─────────

  List<Widget> _body(VerdictStyle style) {
    final edited = data.edited
        ? const [
            Align(
              alignment: Alignment.centerLeft,
              child: StatusChip.neutral('Edited', icon: LucideIcons.pencil),
            ),
            SizedBox(height: 10),
          ]
        : const <Widget>[];

    switch (data.state) {
      case VerdictState.verifiedMatch:
        return [...edited, _mainCard()];

      case VerdictState.likelyMatch:
        return [
          ...edited,
          if (data.holdDispatch) ...[
            NoteBanner(
              'Above your ${formatRs(data.ceilingPaisa)} limit. '
              'Check your bank app before you deliver.',
              icon: LucideIcons.triangleAlert,
              tone: NoteTone.warning,
            ),
            const SizedBox(height: 12),
          ],
          _mainCard(),
        ];

      case VerdictState.multipleCandidates:
        return [
          ...edited,
          const Padding(
            padding: EdgeInsets.only(bottom: 10, left: 2),
            child: Overline('Possible matches'),
          ),
          for (final c in data.candidates) ...[
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(c.name, style: AppText.bodyMedium)),
                      Text(formatRs(c.amountPaisa), style: AppText.bodyMedium),
                    ],
                  ),
                  Text(
                    c.detail,
                    style:
                        AppText.small.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const NoteBanner(
            'Open your bank app, find the right one, then ask the owner to select it.',
          ),
        ];

      case VerdictState.receiptAlreadyFulfilled:
        return [
          ...edited,
          _mainCard(),
          const SizedBox(height: 12),
          const NoteBanner(
            'Buyers sometimes send an old screenshot by mistake. Ask politely for the new one.',
          ),
        ];

      case VerdictState.conflictAlreadyClaimed:
        return [
          ...edited,
          for (final o in data.orders) ...[
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(o.label, style: AppText.bodyMedium)),
                      const StatusChip(
                        label: 'On hold',
                        color: AppColors.conflict,
                        tint: AppColors.conflictTint,
                        icon: LucideIcons.lock,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    o.detail,
                    style:
                        AppText.small.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ];

      case VerdictState.predatesLedger:
        return [
          ...edited,
          _mainCard(),
          const SizedBox(height: 12),
          const NoteBanner(
            'Marking it used stops the same screenshot being sent again later.',
          ),
        ];

      case VerdictState.noPaymentFound:
        if (data.mismatch) {
          return [
            ...edited,
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Overline('Compare'),
                  const SizedBox(height: 8),
                  KvRow(
                    'Screenshot says',
                    formatRs(data.screenshotAmountPaisa ?? 0),
                    valueColor: AppColors.none,
                  ),
                  KvRow(
                    'Actually received',
                    formatRs(data.actualAmountPaisa ?? 0),
                    valueColor: AppColors.verified,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(),
                  ),
                  KvRow('Transaction ID', data.transactionId ?? '—', mono: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const NoteBanner(
              'The amount on the screenshot is different. Ask the buyer to send the receipt again.',
              icon: LucideIcons.triangleAlert,
              tone: NoteTone.danger,
            ),
          ];
        }
        return [
          ...edited,
          _mainCard(),
          const SizedBox(height: 12),
          const NoteBanner(
            "Bank transfers can take a few minutes. We'll recheck automatically when a new payment arrives.",
            icon: LucideIcons.refreshCw,
          ),
        ];
    }
  }

  Widget _mainCard() {
    final children = <Widget>[];
    for (var s = 0; s < data.sections.length; s++) {
      if (s > 0) {
        children.add(const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Divider(),
        ));
      }
      for (final r in data.sections[s]) {
        children.add(KvRow(
          r.$1,
          r.$2,
          mono: r.$1 == 'Transaction ID',
        ));
      }
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Overline(data.eyebrow),
          if (data.showAmount) ...[
            const SizedBox(height: 6),
            Text(formatRs(data.amountPaisa), style: AppText.amount),
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 6),
          ] else
            const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  // ───────── actions (PRD §9.1 "UI actions", exact labels) ─────────

  List<Widget> _actions() {
    Widget primary(String label, VerdictAction a) =>
        AppButton(label: label, onPressed: () => onAction(a));
    Widget secondary(String label, VerdictAction a) => AppButton(
          label: label,
          kind: AppButtonKind.secondary,
          onPressed: () => onAction(a),
        );
    Widget ghost(String label, VerdictAction a) => AppButton(
          label: label,
          kind: AppButtonKind.ghost,
          onPressed: () => onAction(a),
        );
    Widget danger(String label, VerdictAction a) => AppButton(
          label: label,
          kind: AppButtonKind.danger,
          onPressed: () => onAction(a),
        );

    switch (data.state) {
      case VerdictState.verifiedMatch:
        return [
          primary('Confirm order', VerdictAction.confirmOrder),
          ghost('Not now', VerdictAction.notNow),
        ];
      case VerdictState.likelyMatch:
        return data.holdDispatch
            ? [
                primary('Link payment & hold order', VerdictAction.linkAndHold),
                secondary(
                  'Owner: confirm in bank app',
                  VerdictAction.ownerConfirmInBank,
                ),
              ]
            : [
                primary('Link payment to this order', VerdictAction.linkPayment),
                ghost('Not now', VerdictAction.notNow),
              ];
      case VerdictState.multipleCandidates:
        return [
          primary('Check again', VerdictAction.checkAgain),
          secondary('Owner: pick the payment', VerdictAction.ownerPickPayment),
        ];
      case VerdictState.receiptAlreadyFulfilled:
        return [
          danger('Reject screenshot', VerdictAction.rejectScreenshot),
          ghost('View original order', VerdictAction.viewOriginalOrder),
        ];
      case VerdictState.conflictAlreadyClaimed:
        return [
          primary('Owner: choose an order', VerdictAction.ownerChooseOrder),
          ghost('Back to home', VerdictAction.backToHome),
        ];
      case VerdictState.predatesLedger:
        return [
          primary('I checked — mark as used', VerdictAction.markUsed),
          ghost('Not now', VerdictAction.notNow),
        ];
      case VerdictState.noPaymentFound:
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
}

class _Actions extends StatelessWidget {
  final List<Widget> actions;
  final double bottomInset;

  const _Actions({required this.actions, required this.bottomInset});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        4,
        AppSpacing.screen,
        10 + bottomInset,
      ),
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
