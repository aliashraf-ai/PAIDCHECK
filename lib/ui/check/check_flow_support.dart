/// Pieces of the check flow that need no state: what the review form starts
/// from, how its result becomes a [CheckInput], the wording for a refused
/// action, and the paywall shown when no free check is left.
library;

import 'package:flutter/material.dart';

import '../../actions/action_result.dart';
import '../../bridge/host_port.dart';
import '../../check/check_flow.dart';
import '../../core/models/models.dart';
import '../../core/names.dart';
import '../paywall/license_key_screen.dart';
import '../paywall/paywall_screen.dart';
import 'review_screen.dart';

/// What the review form starts from.
class ReviewSeed {
  final ReceiptFields fields;
  final String sha;
  final bool tidUnclear;
  final int? parent;
  final String? debugText;

  const ReviewSeed(this.fields, this.sha, {this.tidUnclear = false, this.parent, this.debugText});

  /// The person's confirmed details as a check to run. Anything they changed
  /// from [fields] marks it edited.
  CheckInput inputFrom(ReviewResult r) {
    final tid = normaliseTid(r.tid);
    final name = normaliseName(r.payerName);
    final base = fields;
    final edited = r.amountPaisa != base.amountPaisa || tid != base.tid || name != base.payerName;
    return CheckInput(
      fields: ReceiptFields(
        network: base.network,
        tid: tid,
        amountPaisa: r.amountPaisa,
        payerName: name,
        payerDigits: base.payerDigits,
        receiptTime: base.receiptTime,
      ),
      imageSha256: sha,
      edited: edited,
      orderNote: r.orderNote,
      parentCheckId: parent,
    );
  }
}

String intakeErrorMessage(ImageIntakeError? error) => switch (error) {
  ImageIntakeError.notAnImage => 'Send a screenshot or photo of the receipt.',
  ImageIntakeError.tooLarge => 'That image is too large to read.',
  _ => "Couldn't open that image. Try sharing it again.",
};

String refusalMessage(RefusalReason reason) => switch (reason) {
  RefusalReason.noTid => 'No transaction ID to mark.',
  RefusalReason.needsOwnerConfirmation => 'The owner must confirm this in the bank app.',
  RefusalReason.notAllowed => "That can't be done now.",
};

/// The paywall for "no free check left", with the license-key screen one tap
/// away. Completes when the person leaves it.
Future<void> showLimitPaywall(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (ctx) => PaywallScreen(
      limitReached: true,
      onEnterKey: () =>
          Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const LicenseKeyScreen())),
    ),
  ),
);
