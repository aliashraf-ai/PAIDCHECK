import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../actions/action_context.dart';
import '../actions/check_actions.dart';
import '../bridge/host_port.dart';
import '../check/check_evaluator.dart';
import '../check/check_flow.dart';
import '../check/mlkit_ocr_engine.dart';
import '../check/receipt_extractor.dart';
import '../check/receipt_rules_loader.dart';
import '../check/screenshot_reader.dart';
import 'data_providers.dart';
import 'plan_providers.dart';

/// Android host: shared/picked image, FLAG_SECURE, closing the share task.
final channelHostProvider = Provider<ChannelHost>((ref) => const ChannelHost());
final imageSourceProvider = Provider<ImageSource>((ref) => ref.watch(channelHostProvider));
final screenSecurityProvider = Provider<ScreenSecurity>((ref) => ref.watch(channelHostProvider));
final shareHostProvider = Provider<ShareHost>((ref) => ref.watch(channelHostProvider));

final checkEvaluatorProvider = Provider<CheckEvaluator>((ref) => CheckEvaluator(
      ledger: ref.watch(ledgerRepositoryProvider),
      checks: ref.watch(checkRepositoryProvider),
      used: ref.watch(usedReceiptRepositoryProvider),
      gaps: ref.watch(trackingGapRepositoryProvider),
      settings: ref.watch(settingsRepositoryProvider),
    ));

final checkActionsProvider = Provider<CheckActions>((ref) => CheckActions(ActionContext(
      ledger: ref.watch(ledgerRepositoryProvider),
      checks: ref.watch(checkRepositoryProvider),
      used: ref.watch(usedReceiptRepositoryProvider),
      conflicts: ref.watch(conflictRepositoryProvider),
      evaluator: ref.watch(checkEvaluatorProvider),
      tx: ref.watch(transactionRunnerProvider),
      clock: ref.watch(trustedClockProvider),
    )));

/// The check flow, ready once the receipt rules have loaded.
final checkFlowProvider = FutureProvider<CheckFlow>((ref) async {
  final rules = await loadReceiptRules();
  final generic = await loadGenericExtractor();
  final look = await loadNotificationLook();
  return CheckFlow(
    reader: ScreenshotReader(
      ocr: const MlKitOcrEngine(),
      extractor: ReceiptExtractor(rules, generic: generic),
      captureDebugText: kDebugMode,
      notificationLook: look,
    ),
    gate: ref.watch(planGateProvider),
    evaluator: ref.watch(checkEvaluatorProvider),
    ledger: ref.watch(ledgerRepositoryProvider),
    checks: ref.watch(checkRepositoryProvider),
    used: ref.watch(usedReceiptRepositoryProvider),
    conflicts: ref.watch(conflictRepositoryProvider),
    tx: ref.watch(transactionRunnerProvider),
    clock: ref.watch(trustedClockProvider),
    drainInbox: () async {
      await ref.read(inboxIngestorProvider).drain();
    },
  );
});
