import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  static const _key = String.fromEnvironment('GEMINI_API_KEY');
  late final Future<Investigation> _result = _run();

  Future<Investigation> _run() async {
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
      planner: _key.isEmpty ? null : const GeminiPlanner(_key),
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
            ],
          );
        },
      );
}
