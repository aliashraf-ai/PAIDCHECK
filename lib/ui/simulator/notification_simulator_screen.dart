import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bridge/paidcheck_channel.dart';
import '../../ledger/inbox_ingestor.dart';
import '../../app_providers.dart';
import '../ledger/ledger_screen.dart';

/// Debug-only Notification Simulator screen (§15.3, §16 M2).
///
/// Used to simulate synthetic notifications using allowlist rules placeholder formats
/// and verify ledger entries end-to-end. Excluded from release builds.
class NotificationSimulatorScreen extends ConsumerStatefulWidget {
  const NotificationSimulatorScreen({super.key});

  @override
  ConsumerState<NotificationSimulatorScreen> createState() =>
      _NotificationSimulatorScreenState();
}

class _NotificationSimulatorScreenState
    extends ConsumerState<NotificationSimulatorScreen> {
  final _packages = const [
    {'name': 'JazzCash', 'id': 'com.techlogix.mobilinkcustomer'},
    {'name': 'Easypaisa', 'id': 'com.easypaisa.easypaisa'},
    {'name': 'SadaPay', 'id': 'com.sadapay.app'},
    {'name': 'NayaPay', 'id': 'com.nayapay.app'},
    {'name': 'Meezan Bank', 'id': 'com.meezan.mbl'},
    {'name': 'HBL Mobile', 'id': 'com.hbl.android'},
    {'name': 'WhatsApp (Denied)', 'id': 'com.whatsapp'},
  ];

  late String _selectedPackage;
  final _titleController = TextEditingController();
  final _textController = TextEditingController();

  bool _isSimulating = false;
  Map<String, dynamic>? _lastResult;
  int _lastIngestedCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedPackage = _packages.first['id']!;
    _applyPreset(0);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _applyPreset(int index) {
    switch (index) {
      case 0: // JazzCash Positive
        setState(() {
          _selectedPackage = 'com.techlogix.mobilinkcustomer';
          _titleController.text = 'JazzCash';
          _textController.text =
              'You have received Rs 1,500.00 from Ahmed Khan (03001234567). TID: ABC123456789';
        });
        break;
      case 1: // Easypaisa Positive
        setState(() {
          _selectedPackage = 'com.easypaisa.easypaisa';
          _titleController.text = 'Easypaisa';
          _textController.text =
              'You have received Rs 3,200.50 from Bilal Hussain (03451234567). Transaction ID: EP9876543210';
        });
        break;
      case 2: // SadaPay Positive
        setState(() {
          _selectedPackage = 'com.sadapay.app';
          _titleController.text = 'SadaPay';
          _textController.text =
              'Received Rs 2,500.00 from Zainab Tariq TID: SP456789123';
        });
        break;
      case 3: // NayaPay Positive
        setState(() {
          _selectedPackage = 'com.nayapay.app';
          _titleController.text = 'NayaPay';
          _textController.text =
              'You have received Rs 4,000.00 from Usman Tariq. Reference: NP11223344';
        });
        break;
      case 4: // Meezan Bank Positive
        setState(() {
          _selectedPackage = 'com.meezan.mbl';
          _titleController.text = 'Meezan Bank';
          _textController.text =
              'Your account has been credited with PKR 15,000.00 from Fatima Bibi. Ref: MZ99887766';
        });
        break;
      case 5: // HBL Mobile Positive
        setState(() {
          _selectedPackage = 'com.hbl.android';
          _titleController.text = 'HBL Mobile';
          _textController.text =
              'Credited PKR 10,000.00 from Kamran Akmal Reference: HBL554433';
        });
        break;
      case 6: // Outgoing (Negative)
        setState(() {
          _selectedPackage = 'com.techlogix.mobilinkcustomer';
          _titleController.text = 'JazzCash';
          _textController.text =
              'You have sent Rs 2,000.00 to Hassan Raza. TID: OUT123456789';
        });
        break;
      case 7: // OTP Alert (Negative)
        setState(() {
          _selectedPackage = 'com.easypaisa.easypaisa';
          _titleController.text = 'Easypaisa';
          _textController.text = 'Your OTP code is 9182. Valid for 5 minutes.';
        });
        break;
      case 8: // Denied Package (WhatsApp)
        setState(() {
          _selectedPackage = 'com.whatsapp';
          _titleController.text = 'WhatsApp';
          _textController.text = 'Received Rs 500 from Contact';
        });
        break;
    }
  }

  Future<void> _postSystemNotification() async {
    setState(() {
      _isSimulating = true;
      _lastResult = null;
    });

    try {
      final ok = await PaidCheckBridge.postNotification(
        title: _titleController.text.trim().isEmpty ? 'PaidCheck' : _titleController.text.trim(),
        text: _textController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? 'System notification posted! Listener will intercept it.'
                : 'Failed to post system notification (check notification permission).'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error posting notification: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSimulating = false;
        });
      }
    }
  }

  Future<void> _simulate() async {
    setState(() {
      _isSimulating = true;
      _lastResult = null;
    });

    try {
      // 1. Post to native simulator
      final res = await PaidCheckBridge.simulateNotification(
        package: _selectedPackage,
        title: _titleController.text.trim().isEmpty ? null : _titleController.text.trim(),
        text: _textController.text.trim(),
      );

      // 2. Ingest into Dart ledger
      final db = ref.read(databaseProvider);
      final ingestor = InboxIngestor(db);
      final count = await ingestor.drain();

      if (mounted) {
        setState(() {
          _lastResult = res;
          _lastIngestedCount = count;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Simulation error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSimulating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Simulator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'View Ledger',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LedgerScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.bug_report, color: Colors.amber.shade900),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Debug Companion: Simulates incoming notifications through native filter, parser, inbox, and ledger pipeline.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Quick Fixture Presets:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  label: const Text('JazzCash +'),
                  onPressed: () => _applyPreset(0),
                ),
                ActionChip(
                  label: const Text('Easypaisa +'),
                  onPressed: () => _applyPreset(1),
                ),
                ActionChip(
                  label: const Text('SadaPay +'),
                  onPressed: () => _applyPreset(2),
                ),
                ActionChip(
                  label: const Text('NayaPay +'),
                  onPressed: () => _applyPreset(3),
                ),
                ActionChip(
                  label: const Text('Meezan +'),
                  onPressed: () => _applyPreset(4),
                ),
                ActionChip(
                  label: const Text('HBL +'),
                  onPressed: () => _applyPreset(5),
                ),
                ActionChip(
                  label: const Text('Outgoing (Reject)'),
                  onPressed: () => _applyPreset(6),
                ),
                ActionChip(
                  label: const Text('OTP (Reject)'),
                  onPressed: () => _applyPreset(7),
                ),
                ActionChip(
                  label: const Text('WhatsApp (Denied)'),
                  onPressed: () => _applyPreset(8),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedPackage,
              decoration: const InputDecoration(
                labelText: 'Source App Package',
                border: OutlineInputBorder(),
              ),
              items: _packages.map((p) {
                return DropdownMenuItem(
                  value: p['id'],
                  child: Text('${p['name']} (${p['id']})'),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedPackage = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Notification Title (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notification Text / BigText',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _isSimulating ? null : _simulate,
                icon: _isSimulating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: const Text('Simulate & Ingest to Ledger'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _isSimulating ? null : _postSystemNotification,
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Post System Notification (Live OS Pipeline)'),
              ),
            ),
            const SizedBox(height: 24),
            if (_lastResult != null) ...[
              const Text(
                'Simulation Pipeline Result:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 0,
                color: _lastResult!['matched'] == true
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: _lastResult!['matched'] == true
                        ? Colors.green.shade300
                        : Colors.red.shade300,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _lastResult!['matched'] == true
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: _lastResult!['matched'] == true
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _lastResult!['matched'] == true
                                ? 'Parsed & Ingested Successfully'
                                : 'Notification Dropped / Ignored',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _lastResult!['matched'] == true
                                  ? Colors.green.shade900
                                  : Colors.red.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_lastResult!['matched'] == true) ...[
                        Text('Network: ${_lastResult!["network"]}'),
                        Text('Extracted Amount: ${_lastResult!["amount_raw"]}'),
                        Text('Sender Name: ${_lastResult!["sender_name"] ?? "(none)"}'),
                        Text('Sender Digits: ${_lastResult!["sender_digits"] ?? "(none)"}'),
                        Text('TID: ${_lastResult!["transaction_id"] ?? "(none)"}'),
                        Text('Rule ID: ${_lastResult!["rule_id"]}'),
                        Text('Inbox Row ID: ${_lastResult!["inbox_id"]}'),
                        const Divider(),
                        Text(
                          'Ledger Ingestor: $_lastIngestedCount new payment(s) saved to paidcheck.db',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ] else ...[
                        Text(
                          'Reason: ${_lastResult!["reason"] ?? "Rule did not match"}',
                          style: TextStyle(color: Colors.red.shade900),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LedgerScreen()),
                  );
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Open Ledger to View Saved Entry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
