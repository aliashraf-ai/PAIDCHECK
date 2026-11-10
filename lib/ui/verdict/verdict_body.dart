/// The middle of the verdict screen: what the card and notes say for each of the
/// seven verdicts. Pure layout from [VerdictScreenData]; the copy lives in
/// VerdictStyle and PRD §9.1.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';
import 'resend_request.dart';

// ───────── body ─────────

List<Widget> verdictBody(VerdictScreenData data) {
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
    case VerdictCode.verifiedMatch:
      return [...edited, _mainCard(data)];

    case VerdictCode.likelyMatch:
      return [
        ...edited,
        if (data.linked) ...[
          const NoteBanner(
            'This payment is linked to the order. Confirm the order once it is done, '
            'or unlink the payment if the order was cancelled.',
            icon: LucideIcons.link,
          ),
          const SizedBox(height: 12),
        ],
        if (data.holdDispatch) ...[
          NoteBanner(
            'Above your ${formatRs(data.ceilingPaisa)} limit. '
            'Check your bank app before you deliver.',
            icon: LucideIcons.triangleAlert,
            tone: NoteTone.warning,
          ),
          const SizedBox(height: 12),
        ],
        _mainCard(data),
      ];

    case VerdictCode.multipleCandidates:
      return [
        ...edited,
        const Padding(padding: EdgeInsets.only(bottom: 10, left: 2), child: Overline('Possible matches')),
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
                Text(c.detail, style: AppText.small.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const NoteBanner('Open your bank app, find the right one, then ask the owner to select it.'),
      ];

    case VerdictCode.receiptAlreadyFulfilled:
      return [
        ...edited,
        _mainCard(data),
        const SizedBox(height: 12),
        const NoteBanner('Buyers sometimes send an old screenshot by mistake. Ask politely for the new one.'),
      ];

    case VerdictCode.conflictAlreadyClaimed:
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
                Text(o.detail, style: AppText.small.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ];

    case VerdictCode.predatesLedger:
      return [
        ...edited,
        _mainCard(data),
        const SizedBox(height: 12),
        const NoteBanner('Marking it used stops the same screenshot being sent again later.'),
      ];

    case VerdictCode.noPaymentFound:
      if (data.nameMissing) {
        return [
          ...edited,
          NoteBanner(
            data.manualNote ??
                "Receipt doesn't show the sender's name. A payment of this amount arrived around that time. "
                    "Ask the buyer to expand 'Additional Information' and resend, or confirm yourself.",
            icon: LucideIcons.triangleAlert,
            tone: NoteTone.warning,
          ),
          const SizedBox(height: 12),
          _manualCard(data),
          const SizedBox(height: 12),
          const ResendButton(),
          const SizedBox(height: 12),
          if (data.linked)
            const NoteBanner(
              'This payment is linked to the order. Confirm the order once you have checked the sender, '
              'or unlink the payment if the order was cancelled.',
              icon: LucideIcons.link,
            )
          else
            const NoteBanner(
              'Only link it after you have checked the sender in your bank app. Linking needs your PIN.',
              icon: LucideIcons.triangleAlert,
              tone: NoteTone.warning,
            ),
        ];
      }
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
                KvRow('Screenshot says', formatRs(data.screenshotAmountPaisa ?? 0), valueColor: AppColors.none),
                KvRow('Actually received', formatRs(data.actualAmountPaisa ?? 0), valueColor: AppColors.verified),
                const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider()),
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
        _mainCard(data),
        const SizedBox(height: 12),
        const NoteBanner(
          "Bank transfers can take a few minutes. We'll recheck automatically when a new payment arrives.",
          icon: LucideIcons.refreshCw,
        ),
      ];
  }
}

Widget _mainCard(VerdictScreenData data) {
  final children = <Widget>[];
  for (var s = 0; s < data.sections.length; s++) {
    if (s > 0) {
      children.add(const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider()));
    }
    for (final r in data.sections[s]) {
      children.add(KvRow(r.$1, r.$2, mono: r.$1 == 'Transaction ID'));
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

/// The orange state's main card: who sent the payment that fits, how much, and when it arrived, all big,
/// then what the screenshot did show.
Widget _manualCard(VerdictScreenData data) {
  return AppCard(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Overline('Payment that arrived'),
        const SizedBox(height: 8),
        if (data.manualName != null) Text(data.manualName!, style: AppText.display),
        const SizedBox(height: 4),
        Text(formatRs(data.amountPaisa), style: AppText.amount),
        if (data.manualTime != null) ...[
          const SizedBox(height: 4),
          Text(data.manualTime!, style: AppText.h1),
        ],
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 6),
        Overline(data.eyebrow),
        const SizedBox(height: 6),
        for (final s in data.sections)
          for (final r in s) KvRow(r.$1, r.$2),
      ],
    ),
  );
}