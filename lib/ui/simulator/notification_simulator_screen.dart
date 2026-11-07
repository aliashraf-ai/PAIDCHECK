import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../ledger/ledger_screen.dart';
import 'simulator_presets.dart';
import 'simulator_result_card.dart';

/// Debug-only Notification Simulator screen (§15.3, §16 M2).
///
/// Used to simulate synthetic notifications through the shipped rules and the generic extractor
/// and verify ledger entries end-to-end. Excluded from release builds.
class NotificationSimulatorScreen extends ConsumerStatefulWidget {
  const NotificationSimulatorScreen({super.key});

  @override
  ConsumerState<NotificationSimulatorScreen> createState() => _NotificationSimulatorScreenState();
}

class _NotificationSimulatorScreenState extends ConsumerState<NotificationSimulatorScreen> {
  late String _selectedPackage;
  final _titleController = TextEditingController();
  final _textController = TextEditingController();

  bool _isSimulating = false;
  Map<String, dynamic>? _lastResult;
  int _lastIngestedCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedPackage = simulatorPackages.first.id;
    _apply(simulatorPresets.first);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _apply(SimulatorPreset preset) {
    setState(() {
      _selectedPackage = preset.package;
      _titleController.text = preset.title;
      _textController.text = preset.text;
    });
  }

  void _openLedger() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LedgerScreen()));

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _postSystemNotification() async {
    setState(() {
      _isSimulating = true;
      _lastResult = null;
    });

    try {
      final title = _titleController.text.trim();
      final ok = await ref
          .read(notificationSimulatorProvider)
          .postSystemNotification(
            title: title.isEmpty ? 'PaidCheck' : title,
            text: _textController.text.trim(),
          );
      _say(
        ok
            ? 'System notification posted! Listener will intercept it.'
            : 'Failed to post system notification (check notification permission).',
      );
    } catch (e) {
      _say('Error posting notification: $e');
    } finally {
      if (mounted) setState(() => _isSimulating = false);
    }
  }

  Future<void> _simulate() async {
    setState(() {
      _isSimulating = true;
      _lastResult = null;
    });

    try {
      // 1. Post to native simulator
      final title = _titleController.text.trim();
      final res = await ref
          .read(notificationSimulatorProvider)
          .simulate(
            package: _selectedPackage,
            title: title.isEmpty ? null : title,
            text: _textController.text.trim(),
          );

      // 2. Ingest into Dart ledger
      final count = await ref.read(inboxIngestorProvider).drain();

      if (mounted) {
        setState(() {
          _lastResult = res;
          _lastIngestedCount = count;
        });
      }
    } catch (e) {
      _say('Simulation error: $e');
    } finally {
      if (mounted) setState(() => _isSimulating = false);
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
            onPressed: _openLedger,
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
            const Text('Quick Fixture Presets:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in simulatorPresets)
                  ActionChip(label: Text(p.label), onPressed: () => _apply(p)),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedPackage,
              decoration: const InputDecoration(
                labelText: 'Source App Package',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final p in simulatorPackages)
                  DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.id})')),
              ],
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
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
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
            if (_lastResult != null)
              SimulatorResultCard(
                result: _lastResult!,
                ingestedCount: _lastIngestedCount,
                onOpenLedger: _openLedger,
              ),
          ],
        ),
      ),
    );
  }
}
