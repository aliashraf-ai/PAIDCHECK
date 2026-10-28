import 'package:flutter/material.dart';

import '../kit/kit.dart';
import '../verdict/owner_pin_sheet.dart';
import '../view_models.dart';

/// "I confirmed this payment in my bank app", then the Owner PIN (PRD §9.4
/// ConfirmOrder with hold_dispatch, SelectCandidate).
Future<bool> confirmInBankThenPin(
  BuildContext context, {
  String title = 'Check your bank app',
  String body = 'This payment is above your value limit. Open your bank app and confirm the money has arrived.',
  String button = 'I confirmed this payment in my bank app',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(button)),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  return showOwnerPinSheet(context);
}

/// Lets the owner choose which of several matching payments is the real one.
/// Returns the index into [options], or null.
Future<int?> pickPayment(BuildContext context, List<CandidateView> options) {
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Which payment is this order?', style: AppText.title),
            const SizedBox(height: 12),
            for (var i = 0; i < options.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${options[i].name} · ${formatRs(options[i].amountPaisa)}'),
                subtitle: Text(options[i].detail),
                onTap: () => Navigator.of(context).pop(i),
              ),
          ],
        ),
      ),
    ),
  );
}
