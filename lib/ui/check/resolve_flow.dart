import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../actions/action_result.dart';
import '../../check/check_flow.dart';
import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../history/resolve_conflict_screen.dart';
import '../kit/kit.dart';
import '../view_models.dart';

/// Opens "Resolve conflict" for verdict 5 (the Owner PIN has been entered) and
/// runs the owner's choice. [onResolved] is called once it is done.
Future<void> openResolveConflict(
  BuildContext context,
  WidgetRef ref,
  CheckOutcome o, {
  required VoidCallback onResolved,
}) async {
  final conflict = o.conflict;
  final payment = o.payment;
  final other = o.otherClaimant;
  if (conflict == null || payment == null || other == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("This conflict can't be opened now.")));
    return;
  }
  // Order A is the earlier order, B the newer; the choice is relative to that,
  // whichever of the two this check is.
  final thisIsA = conflict.checkAId == o.check.id;
  String detail(ScreenshotCheck c) =>
      '${formatRs(c.receiptAmountPaisa ?? payment.amountPaisa)} · ${displayName(c.receiptPayerName)}';
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (ctx) => ResolveConflictScreen(
        amountPaisa: payment.amountPaisa,
        from: displayName(payment.senderName),
        via: networkLabel(payment.network.id),
        orderA: OrderView(
          label: 'Order A',
          detail: detail(thisIsA ? o.check : other),
          thisCheck: thisIsA,
        ),
        orderB: OrderView(
          label: 'Order B',
          detail: detail(thisIsA ? other : o.check),
          thisCheck: !thisIsA,
        ),
        onResolve: (choice) async {
          final r = await ref.read(checkActionsProvider).resolveConflict.run(conflict.id, choice);
          if (ctx.mounted) Navigator.of(ctx).pop();
          if (r is ActionDone) onResolved();
        },
      ),
    ),
  );
}
