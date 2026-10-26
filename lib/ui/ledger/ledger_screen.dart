import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../kit/kit.dart';

/// Raw ledger inspector, reached only from the debug tools. The real
/// Payments screen is `ui/payments/payments_screen.dart`.
class LedgerScreen extends ConsumerWidget {
  const LedgerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payments = ref.watch(paymentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Ledger (debug)')),
      body: payments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading ledger: $e')),
        data: (rows) => rows.isEmpty
            ? const Center(child: Text('No payments in ledger yet'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = rows[i];
                  return Card(
                    child: ListTile(
                      title: Text('${formatRs(p.amountPaisa)} · ${p.status.name}'),
                      subtitle: Text(
                        '${displayName(p.senderName)} · ${networkLabel(p.network.id)}\n'
                        'TID ${p.transactionId ?? '—'} · ${formatRelative(p.receivedAt)}',
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
