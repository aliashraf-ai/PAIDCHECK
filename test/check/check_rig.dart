import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:paidcheck/actions/action_context.dart';
import 'package:paidcheck/actions/check_actions.dart';
import 'package:paidcheck/billing/device_key.dart';
import 'package:paidcheck/billing/license_api.dart';
import 'package:paidcheck/billing/license_manager.dart';
import 'package:paidcheck/billing/install_id.dart';
import 'package:paidcheck/billing/plan_gate.dart';
import 'package:paidcheck/billing/plan_token.dart';
import 'package:paidcheck/billing/secret_store.dart';
import 'package:paidcheck/billing/trusted_clock.dart';
import 'package:paidcheck/check/check_evaluator.dart';
import 'package:paidcheck/check/check_flow.dart';
import 'package:paidcheck/check/ocr_engine.dart';
import 'package:paidcheck/check/receipt_extractor.dart';
import 'package:paidcheck/check/receipt_rules.dart';
import 'package:paidcheck/check/screenshot_reader.dart';
import 'package:paidcheck/core/db/check_repository.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/db/free_usage_repository.dart';
import 'package:paidcheck/core/db/receipt_repositories.dart';
import 'package:paidcheck/core/db/settings_repository.dart';
import 'package:paidcheck/core/db/tracking_gap_repository.dart';
import 'package:paidcheck/core/db/transaction_runner.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/time.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';

/// 20 Oct 2026, 14:40 UTC. Receipts below say 14:30.
final now0 = DateTime.utc(2026, 10, 20, 14, 40).millisecondsSinceEpoch;
int at(int h, int m) => DateTime.utc(2026, 10, 20, h, m).millisecondsSinceEpoch;

class FakeOcr implements OcrEngine {
  List<String>? lines;
  int calls = 0;

  @override
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes) async {
    calls++;
    if (lines == null) throw StateError('ocr failed');
    return [for (final l in lines!) OcrLine(l)];
  }
}

/// A plan gate that is Pro or free without any licence machinery.
class FakeGate implements PlanGate {
  bool pro;
  FakeGate({this.pro = true});
  @override
  Future<PlanInfo> info() async => PlanInfo(isPro: pro, freeChecksLeft: 5);
  @override
  Future<GateDecision> authorizeNewCheck() async => const GateDecision.allowed();
  @override
  Future<bool> canViewPayments() async => pro;
}

/// The Worker's free-check counter: five per phone per week.
class FakeFreeServer implements FreeCheckApi {
  int used = 0;
  bool offline = false;
  int calls = 0;
  int? staleUsed;

  @override
  Future<FreeReply> useFreeCheck({required String deviceKey, required String installId}) async {
    calls++;
    if (offline) return const FreeReply(FreeOutcome.unreachable);
    if (used >= 5) return const FreeReply(FreeOutcome.limitReached, used: 5);
    used++;
    return FreeReply(FreeOutcome.ok, used: staleUsed ?? used);
  }
}

class FakeDevice implements DeviceKeyProvider {
  String? key = 'd' * 64;
  @override
  Future<String?> read() async => key;
}

class _NoServer implements LicenseApi {
  @override
  Future<LicenseReply> activate({required String key, required String installId}) async =>
      const LicenseReply(LicenseOutcome.unreachable);
  @override
  Future<LicenseReply> refresh({required String key, required String installId}) async =>
      const LicenseReply(LicenseOutcome.unreachable);
}

class Rig {
  final db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
  final clock = FixedClock(now0);
  final ocr = FakeOcr();
  final server = FakeFreeServer();
  final device = FakeDevice();
  late final LedgerRepository ledger = DriftLedgerRepository(db);
  late final CheckRepository checks = DriftCheckRepository(db);
  late final UsedReceiptRepository used = DriftUsedReceiptRepository(db);
  late final ConflictRepository conflicts = DriftConflictRepository(db);
  late final TrackingGapRepository gaps = DriftTrackingGapRepository(db);
  late final SettingsRepository settings = DriftSettingsRepository(db);
  late final FreeUsageRepository usage = DriftFreeUsageRepository(db);
  late final TransactionRunner tx = DriftTransactionRunner(db);
  late final CheckEvaluator evaluator =
      CheckEvaluator(ledger: ledger, checks: checks, used: used, gaps: gaps, settings: settings);
  late final PlanGate gate;
  late final CheckFlow flow;
  late final CheckActions actions;
  int drains = 0;
  int _image = 0;

  /// [gate] null = the real free-plan gate on this database.
  Rig({PlanGate? gate}) {
    final trusted = TrustedClock(clock, MemorySecretStore());
    this.gate = gate ??
        PlanGate(
          license: LicenseManager(
            store: MemorySecretStore(),
            api: _NoServer(),
            verifier: TokenVerifier(publicKeys: const {}, packageName: 'com.paidcheck.app'),
            install: InstallId(MemorySecretStore()),
            clock: trusted,
          ),
          usage: usage,
          clock: trusted,
          api: server,
          device: device,
          install: InstallId(MemorySecretStore()),
        );
    final rules = ReceiptRules.fromJson(
      jsonDecode(File('assets/rules/receipt_rules.json').readAsStringSync()) as Map<String, dynamic>,
    );
    flow = CheckFlow(
      reader: ScreenshotReader(ocr: ocr, extractor: ReceiptExtractor(rules, utcOffsetMinutes: 0)),
      gate: this.gate,
      evaluator: evaluator,
      ledger: ledger,
      checks: checks,
      used: used,
      conflicts: conflicts,
      tx: tx,
      clock: clock,
      drainInbox: () async => drains++,
    );
    actions = CheckActions(ActionContext(
      ledger: ledger,
      checks: checks,
      used: used,
      conflicts: conflicts,
      evaluator: evaluator,
      tx: tx,
      clock: clock,
    ));
  }

  Future<void> close() => db.close();

  Uint8List image([String? name]) => Uint8List.fromList(utf8.encode(name ?? 'image${_image++}'));

  /// A payment notification already in the ledger. [amount] in rupees.
  Future<int> pay(
    int amount, {
    String? tid,
    String name = 'Ayesha Khan',
    int? receivedAt,
    String pkg = 'com.jazz',
  }) async {
    await ledger.insertIfNew(PaymentDraft.fromNotification(
      sourcePackage: pkg,
      network: 'jazzcash',
      amountRaw: '$amount',
      transactionId: tid,
      senderName: name,
      receivedAt: receivedAt ?? at(14, 31),
      now: now0,
    )!);
    final all = await ledger.all();
    return all.last.id;
  }

  /// OCR text of a JazzCash receipt, printed time 14:30.
  List<String> receipt(int amount, {String? tid, String? name, String time = '20/10/2026 14:30'}) => [
        'JazzCash',
        'Amount: Rs ${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}',
        if (tid != null) 'Transaction ID: $tid',
        if (name != null) 'From: $name',
        time,
      ];

  /// Share a screenshot: gate, OCR, fast path straight to the verdict.
  Future<CheckOutcome?> scan(List<String> lines, {Uint8List? bytes}) async {
    ocr.lines = lines;
    final intake = await flow.begin(bytes ?? image());
    if (intake is! IntakeRead) return null;
    final ex = intake.reading.extraction;
    if (!ex.fastPath) return null;
    return flow.submit(CheckInput(fields: ex.fields, imageSha256: intake.reading.imageSha256));
  }
}
