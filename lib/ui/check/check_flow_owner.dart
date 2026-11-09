/// The owner-gated steps of a check's screen (Owner PIN, bank-app confirmation,
/// "are you sure"). Each returns the action's result, or null when the owner
/// backed out, so the screen only has to show what happened.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../actions/action_result.dart';
import '../../check/check_flow.dart';
import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../verdict/owner_pin_sheet.dart';
import '../verdict/verdict_data_builder.dart';
import 'owner_prompts.dart';

/// Owner: confirm in bank app. A not-yet-linked check is linked first.
Future<ActionResult?> confirmInBankAndFulfil(
  BuildContext context,
  WidgetRef ref,
  CheckOutcome o,
) async {
  if (!await confirmInBankThenPin(context)) return null;
  final act = ref.read(checkActionsProvider);
  var r = o.check.status == CheckStatus.open ? await act.claimLock.run(o.check.id) : null;
  if (r == null || r is ActionDone) {
    r = await act.markFulfilled.run(o.check.id, ownerConfirmed: true);
  }
  return r;
}

/// Owner: pick the payment, when several look the same.
Future<ActionResult?> pickPaymentAndClaim(
  BuildContext context,
  WidgetRef ref,
  CheckOutcome o,
) async {
  final view = buildVerdictData(o, ref.read(settingsProvider).value ?? AppSettings.defaults);
  final i = await pickPayment(context, view.candidates);
  if (i == null || !context.mounted) return null;
  final sure = await confirmInBankThenPin(
    context,
    title: 'Pick the payment',
    body: 'Only pick it after checking in your bank app.',
    button: 'I verified this payment in my bank app',
  );
  if (!sure) return null;
  return ref.read(checkActionsProvider).claimLock.run(o.check.id, paymentId: o.candidates[i].id);
}

/// Owner: link the one payment that fits a receipt which shows no sender name. Only after the owner
/// has checked the sender in the bank app and entered the PIN.
Future<ActionResult?> linkUnnamedPayment(BuildContext context, WidgetRef ref, CheckOutcome o) async {
  final paymentId = o.check.matchedPaymentId;
  if (paymentId == null) return const ActionRefused(RefusalReason.notAllowed);
  final sure = await confirmInBankThenPin(
    context,
    title: 'Link this payment',
    body: "The receipt doesn't show the sender's name. Only link it after you have checked in your bank app who sent it.",
    button: 'I checked the sender in my bank app',
  );
  if (!sure) return null;
  return ref.read(checkActionsProvider).claimLock.run(o.check.id, paymentId: paymentId);
}

/// Owner: release the linked payment because the order was cancelled.
Future<ActionResult?> unlinkWithPin(BuildContext context, WidgetRef ref, CheckOutcome o) async {
  final ok = await showOwnerPinSheet(context, message: 'Unlinking a payment is an owner action.');
  if (!ok) return null;
  return ref.read(checkActionsProvider).unlink.run(o.check.id);
}

/// Dismiss a check from Needs attention. It stays in History as rejected.
/// A linked or conflicting check holds a payment, so it needs the Owner PIN:
/// a linked one gives the payment back, and in a conflict this order loses and
/// the other order keeps (or gets) the payment.
Future<ActionResult?> dismissCheck(BuildContext context, WidgetRef ref, CheckOutcome o) async {
  final status = o.check.status;
  final holdsPayment = status == CheckStatus.claimed || status == CheckStatus.frozen;
  final effect = switch (status) {
    CheckStatus.claimed => 'The linked payment goes back to unclaimed. ',
    CheckStatus.frozen => 'This order is rejected and the other order keeps the payment. ',
    _ => '',
  };
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Dismiss this check?'),
      content: Text('${effect}It leaves Needs attention and stays in History as rejected.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Dismiss')),
      ],
    ),
  );
  if (sure != true || !context.mounted) return null;
  if (holdsPayment &&
      !await showOwnerPinSheet(
        context,
        message: 'Dismissing an order that holds a payment is an owner action.',
      )) {
    return null;
  }
  final act = ref.read(checkActionsProvider);
  if (status != CheckStatus.frozen) return act.reject.run(o.check.id, dismiss: true);

  final conflict = o.conflict;
  if (conflict == null) return const ActionRefused(RefusalReason.notAllowed);
  final thisIsA = conflict.checkAId == o.check.id;
  return act.resolveConflict.run(
    conflict.id,
    thisIsA ? ConflictResolution.bWins : ConflictResolution.aWins,
  );
}
