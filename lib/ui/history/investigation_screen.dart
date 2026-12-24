import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../agent/gemini_planner.dart';
import '../../agent/investigator.dart';
import '../../state/check_providers.dart';
import '../../state/data_providers.dart';
import '../../state/plan_providers.dart';
import '../kit/kit.dart';

/// Runs the Payment Investigator on one check and shows what it did.
class InvestigationScreen extends ConsumerStatefulWidget {
  final int checkId;

  const InvestigationScreen({super.key, required this.checkId});

  @override
  ConsumerState<InvestigationScreen> createState() => _InvestigationScreenState();
}

class _InvestigationScreenState extends ConsumerState<InvestigationScreen> {
  static const _buildKey = String.fromEnvironment('GEMINI_API_KEY');
  static const _storage = FlutterSecureStorage();
  static const _keyName = 'gemini_api_key';

  final _keyInput = TextEditingController();
  late Future<Investigation> _result = _run();

  @override
  void dispose() {
    _keyInput.dispose();
    super.dispose();
  }

  /// Saves the typed key (empty removes it) and investigates again.
  Future<void> _saveKey() async {
    final key = _keyInput.text.trim();
    if (key.isEmpty) {
      await _storage.delete(key: _keyName);
    } else {
      await _storage.write(key: _keyName, value: key);
    }
    _keyInput.clear();
    if (!mounted) return;
    setState(() {
      _result = _run();
    });
  }

  Future<Investigation> _run() async {
    final key = await _storage.read(key: _keyName) ?? _buildKey;
    final check = await ref.read(checkRepositoryProvider).byId(widget.checkId);
    if (check == null) throw StateError('Check not found');
    return Investigator(
      ledger: ref.read(ledgerRepositoryProvider),
      gaps: ref.read(trackingGapRepositoryProvider),
      settings: ref.read(settingsRepositoryProvider),
      evaluator: ref.read(checkEvaluatorProvider),
    ).run(
      check,
      now: ref.read(trustedClockProvider).nowMillis(),
      planner: key.isEmpty ? null : GeminiPlanner(key),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Investigation>(
        future: _result,
        builder: (context, snapshot) {
          final r = snapshot.data;
          return ScreenFrame(
            title: 'Investigate #${widget.checkId}',
            onBack: () => Navigator.of(context).maybePop(),
            children: [
              if (snapshot.hasError)
                const Text('Could not investigate this check.')
              else if (r == null)
                const Center(child: CircularProgressIndicator())
              else ...[
                Text(r.action.label, style: AppText.title),
                Text(r.reason, style: AppText.small),
                const SizedBox(height: 12),
                const Overline('What the agent did'),
                for (var i = 0; i < r.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text('${i + 1}. ${r.steps[i]}', style: AppText.small),
                  ),
                if (r.buyerMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(r.buyerMessage!),
                  TextButton(
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: r.buyerMessage!)),
                    child: const Text('Copy message'),
                  ),
                ],
              ],
              const SizedBox(height: 24),
              TextField(
                controller: _keyInput,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Gemini API key',
                  helperText: 'Stored on this phone. Save empty to remove it.',
                ),
              ),
              TextButton(
                onPressed: snapshot.connectionState == ConnectionState.done ? _saveKey : null,
                child: const Text('Save key and investigate'),
              ),
            ],
          );
        },
      );
}
