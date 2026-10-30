import 'package:flutter/material.dart';

/// What the native pipeline did with the simulated notification, and how many
/// ledger rows the ingestor then saved.
class SimulatorResultCard extends StatelessWidget {
  final Map<String, dynamic> result;
  final int ingestedCount;
  final VoidCallback onOpenLedger;

  const SimulatorResultCard({
    super.key,
    required this.result,
    required this.ingestedCount,
    required this.onOpenLedger,
  });

  @override
  Widget build(BuildContext context) {
    final matched = result['matched'] == true;
    final accent = matched ? Colors.green : Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Simulation Pipeline Result:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          color: accent.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: accent.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(matched ? Icons.check_circle : Icons.cancel, color: accent.shade800),
                    const SizedBox(width: 8),
                    Text(
                      matched ? 'Parsed & Ingested Successfully' : 'Notification Dropped / Ignored',
                      style: TextStyle(fontWeight: FontWeight.bold, color: accent.shade900),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (matched) ...[
                  Text('Network: ${result["network"]}'),
                  Text('Extracted Amount: ${result["amount_raw"]}'),
                  Text('Sender Name: ${result["sender_name"] ?? "(none)"}'),
                  Text('Sender Digits: ${result["sender_digits"] ?? "(none)"}'),
                  Text('TID: ${result["transaction_id"] ?? "(none)"}'),
                  Text('Rule ID: ${result["rule_id"]}'),
                  Text('Inbox Row ID: ${result["inbox_id"]}'),
                  const Divider(),
                  Text(
                    'Ledger Ingestor: $ingestedCount new payment(s) saved to paidcheck.db',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ] else
                  Text(
                    'Reason: ${result["reason"] ?? "Rule did not match"}',
                    style: TextStyle(color: accent.shade900),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onOpenLedger,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Open Ledger to View Saved Entry'),
        ),
      ],
    );
  }
}
