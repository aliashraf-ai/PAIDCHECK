import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';

/// Resolve conflict (L4). Reached only after the Owner PIN, hence the
/// "Owner unlocked" chip.
class ResolveConflictScreen extends StatefulWidget {
  final int amountPaisa;
  final String from;
  final String via;
  final OrderView orderA;
  final OrderView orderB;
  final ValueChanged<ConflictResolution> onResolve;

  const ResolveConflictScreen({
    super.key,
    required this.amountPaisa,
    required this.from,
    required this.via,
    required this.orderA,
    required this.orderB,
    required this.onResolve,
  });

  @override
  State<ResolveConflictScreen> createState() => _ResolveConflictScreenState();
}

class _ResolveConflictScreenState extends State<ResolveConflictScreen> {
  ConflictResolution _choice = ConflictResolution.aWins;

  String get _cta => switch (_choice) {
        ConflictResolution.aWins => 'Give payment to Order A',
        ConflictResolution.bWins => 'Give payment to Order B',
        ConflictResolution.bothRejected => 'Release the payment',
      };

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      title: 'Resolve conflict',
      onBack: () => Navigator.of(context).maybePop(),
      note: "The other order will be rejected. This can't be undone.",
      actions: [
        AppButton(label: _cta, onPressed: () => widget.onResolve(_choice)),
      ],
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: StatusChip(
            label: 'Owner unlocked',
            color: AppColors.conflict,
            tint: AppColors.conflictTint,
            icon: LucideIcons.lockOpen,
          ),
        ),
        const SizedBox(height: 12),
        PaymentCard(
          eyebrow: 'The payment',
          amount: formatRs(widget.amountPaisa),
          rows: [
            KvRow('From', widget.from),
            KvRow('Via', widget.via),
          ],
        ),
        const SizedBox(height: 20),
        Text('Which order gets this payment?', style: AppText.title),
        const SizedBox(height: 12),
        RadioCard(
          selected: _choice == ConflictResolution.aWins,
          title: widget.orderA.label,
          subtitle: widget.orderA.detail,
          onTap: () => setState(() => _choice = ConflictResolution.aWins),
        ),
        const SizedBox(height: 10),
        RadioCard(
          selected: _choice == ConflictResolution.bWins,
          title: widget.orderB.label,
          subtitle: widget.orderB.detail,
          onTap: () => setState(() => _choice = ConflictResolution.bWins),
        ),
        const SizedBox(height: 10),
        RadioCard(
          selected: _choice == ConflictResolution.bothRejected,
          title: 'Neither — release the payment',
          onTap: () => setState(() => _choice = ConflictResolution.bothRejected),
        ),
      ],
    );
  }
}
