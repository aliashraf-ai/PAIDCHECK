import 'package:flutter/material.dart';

import 'app_card.dart';
import 'kv_row.dart';
import 'tokens.dart';

/// Eyebrow label, big amount, hairline, then key/value rows. Never shows a
/// balance (§10.2).
class PaymentCard extends StatelessWidget {
  final String eyebrow;
  final String? amount;
  final List<KvRow> rows;

  const PaymentCard({
    super.key,
    required this.eyebrow,
    this.amount,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Overline(eyebrow),
          if (amount != null) ...[
            const SizedBox(height: 6),
            Text(amount!, style: AppText.amount),
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 6),
          ] else
            const SizedBox(height: 6),
          ...rows,
        ],
      ),
    );
  }
}
