import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../actions/action_result.dart';
import '../../billing/plan_gate.dart';
import '../../bridge/host_port.dart';
import '../../check/check_evaluator.dart';
import '../../check/check_flow.dart';
import '../../core/models/models.dart';
import '../../core/names.dart';
import '../../state/providers.dart';
import '../history/check_detail_screen.dart';
import '../kit/kit.dart';
import '../paywall/license_key_screen.dart';
import '../paywall/paywall_screen.dart';
import '../verdict/order_confirmed_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import '../verdict/verdict_data_builder.dart';
import '../verdict/verdict_screen.dart';
import '../view_models.dart';
import 'owner_prompts.dart';
import 'resolve_flow.dart';
import 'reading_screen.dart';
import 'review_screen.dart';

/// One screenshot, start to finish (PRD §8, §9): read it, ask for corrections
/// only when needed, show the verdict, run the chosen action. Used for a
/// screenshot shared from WhatsApp and for "Pick from gallery".
class CheckFlowScreen extends ConsumerStatefulWidget {
  /// Where the first image comes from (shared by WhatsApp, or the gallery).
  final Future<ImageIntake> Function(ImageSource) source;

  /// "Check next screenshot" source; null means leave (the share task).
  final Future<ImageIntake> Function(ImageSource)? nextSource;

  /// Leave the flow: close the screen, or finish the share task back to the chat.
  final VoidCallback onFinish;

  const CheckFlowScreen({super.key, required this.source, required this.onFinish, this.nextSource});

  @override
  ConsumerState<CheckFlowScreen> createState() => _CheckFlowScreenState();
}

enum _Phase { reading, review, verdict, confirmed, message }

/// What the review form starts from.
class _Seed {
  final ReceiptFields fields;
  final String sha;
  final bool tidUnclear;
  final int? parent;
  final String? debugText;
  const _Seed(this.fields, this.sha, {this.tidUnclear = false, this.parent, this.debugText});
}

class _CheckFlowScreenState extends ConsumerState<CheckFlowScreen> {
  _Phase _phase = _Phase.reading;
  int _step = 0;
  String? _amountText;
  String _message = '';
  String? _multi;
  _Seed? _seed;
  CheckOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    _start(widget.source);
  }

  void _tell(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _say(String text) => setState(() {
        _phase = _Phase.message;
        _message = text;
      });

  Future<CheckFlow> get _flow => ref.read(checkFlowProvider.future);

  Future<void> _start(Future<ImageIntake> Function(ImageSource) source) async {
    setState(() {
      _phase = _Phase.reading;
      _step = 0;
      _amountText = null;
    });
    final intake = await source(ref.read(imageSourceProvider));
    if (!mounted) return;
    if (intake.error == ImageIntakeError.nothing) return widget.onFinish();
    if (!intake.ok) {
      return _say(switch (intake.error) {
        ImageIntakeError.notAnImage => 'Send a screenshot or photo of the receipt.',
        ImageIntakeError.tooLarge => 'That image is too large to read.',
        _ => "Couldn't open that image. Try sharing it again.",
      });
    }
    _multi = intake.count > 1 ? '1 of ${intake.count} — share them one at a time' : null;

    final read = await (await _flow).begin(intake.bytes!);
    if (!mounted) return;
    switch (read) {
      case IntakeBlocked(:final reason):
        return _blocked(reason);
      case IntakeRead(:final reading):
        final ex = reading.extraction;
        setState(() {
          _step = 1;
          _amountText = ex.fields.amountPaisa == null ? null : formatRs(ex.fields.amountPaisa!);
        });
        if (ex.fastPath) {
          return _submit(CheckInput(fields: ex.fields, imageSha256: reading.imageSha256));
        }
        setState(() {
          _seed = _Seed(
            ex.fields,
            reading.imageSha256,
            tidUnclear: ex.tidUnclear,
            debugText: reading.debugText,
          );
          _phase = _Phase.review;
        });
    }
  }

  /// No free check available (never OCR first, §8.1). Offline: say to connect.
  /// Used up: the paywall, then leave.
  Future<void> _blocked(GateDenied reason) async {
    if (reason == GateDenied.offline) return _say(PlanGate.offlineMessage);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => PaywallScreen(
        limitReached: true,
        onEnterKey: () => Navigator.of(ctx).push(
          MaterialPageRoute<void>(builder: (_) => const LicenseKeyScreen()),
        ),
      ),
    ));
    if (mounted) widget.onFinish();
  }

  Future<void> _submit(CheckInput input) async {
    setState(() {
      _phase = _Phase.reading;
      _step = 2;
    });
    final out = await (await _flow).submit(input);
    if (!mounted) return;
    _show(out);
    if (_multi != null) {
      _tell(_multi!);
      _multi = null;
    }
  }

  void _show(CheckOutcome out) => setState(() {
        _outcome = out;
        _phase = _Phase.verdict;
      });

  void _onReview(ReviewResult r) {
    final seed = _seed!;
    final tid = normaliseTid(r.tid);
    final name = normaliseName(r.payerName);
    final base = seed.fields;
    final edited = r.amountPaisa != base.amountPaisa || tid != base.tid || name != base.payerName;
    _submit(CheckInput(
      fields: ReceiptFields(
        network: base.network,
        tid: tid,
        amountPaisa: r.amountPaisa,
        payerName: name,
        payerDigits: base.payerDigits,
        receiptTime: base.receiptTime,
      ),
      imageSha256: seed.sha,
      edited: edited,
      orderNote: r.orderNote,
      parentCheckId: seed.parent,
    ));
  }

  /// Edit after a verdict starts a NEW check (counted), so the gate applies.
  Future<void> _edit(CheckOutcome o) async {
    final d = await (await _flow).startEdit();
    if (!mounted) return;
    if (!d.allowed) return _blocked(d.denied!);
    setState(() {
      _seed = _Seed(CheckEvaluator.fieldsOf(o.check), o.check.imageSha256, parent: o.check.id);
      _phase = _Phase.review;
    });
  }

  Future<void> _reload(int id) async {
    final out = await (await _flow).outcome(id);
    if (mounted && out != null) _show(out);
  }

  Future<void> _apply(ActionResult r, {required void Function(ScreenshotCheck) done}) async {
    switch (r) {
      case ActionDone(:final check):
        done(check);
      case ActionAborted():
        _tell('Something changed, so here is the new result.');
        await _reload(_outcome!.check.id);
      case ActionRefused(:final reason):
        _tell(switch (reason) {
          RefusalReason.noTid => 'No transaction ID to mark.',
          RefusalReason.needsOwnerConfirmation => 'The owner must confirm this in the bank app.',
          RefusalReason.notAllowed => "That can't be done now.",
        });
    }
  }

  Future<void> _confirmed(ScreenshotCheck check) async {
    await _reload(check.id);
    if (mounted) setState(() => _phase = _Phase.confirmed);
  }

  Future<void> _onAction(VerdictAction a) async {
    final o = _outcome!;
    final id = o.check.id;
    final act = ref.read(checkActionsProvider);
    void leave(ScreenshotCheck _) => widget.onFinish();

    switch (a) {
      case VerdictAction.notNow || VerdictAction.backToHome:
        widget.onFinish();
      case VerdictAction.confirmOrder:
        await _apply(await act.markFulfilled.run(id), done: _confirmed);
      case VerdictAction.linkPayment || VerdictAction.linkAndHold:
        await _apply(await act.claimLock.run(id), done: leave);
      case VerdictAction.ownerConfirmInBank:
        if (!await confirmInBankThenPin(context)) return;
        var r = await act.claimLock.run(id);
        if (r is ActionDone) r = await act.markFulfilled.run(id, ownerConfirmed: true);
        await _apply(r, done: _confirmed);
      case VerdictAction.checkAgain:
        setState(() {
          _phase = _Phase.reading;
          _step = 2;
        });
        final again = await (await _flow).recheck(id);
        if (again != null) _show(again);
      case VerdictAction.ownerPickPayment:
        final view = buildVerdictData(o, ref.read(settingsProvider).value ?? AppSettings.defaults);
        final i = await pickPayment(context, view.candidates);
        if (i == null || !mounted) return;
        const verified = 'I verified this payment in my bank app';
        if (!await confirmInBankThenPin(context,
            title: 'Pick the payment', body: 'Only pick it after checking in your bank app.', button: verified)) {
          return;
        }
        await _apply(await act.claimLock.run(id, paymentId: o.candidates[i].id), done: leave);
      case VerdictAction.rejectScreenshot:
        await _apply(await act.reject.run(id), done: leave);
      case VerdictAction.viewOriginalOrder:
        final original = o.originalCheck;
        if (original == null) return _tell('The original order is no longer in History.');
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => CheckDetailScreen(check: CheckView.fromCheck(original)),
        ));
      case VerdictAction.ownerChooseOrder:
        if (await showOwnerPinSheet(context) && mounted) {
          await openResolveConflict(context, ref, o, onResolved: widget.onFinish);
        }
      case VerdictAction.markUsed:
        if (!await showOwnerPinSheet(context, message: 'Marking a payment as used is an owner action.')) return;
        await _apply(await act.logTid.run(id), done: leave);
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _Phase.reading:
        return ReadingScreen(step: _step, amountText: _amountText, onBack: widget.onFinish);

      case _Phase.review:
        final seed = _seed!;
        return ReviewScreen(
          initialAmountPaisa: seed.fields.amountPaisa,
          initialTid: seed.fields.tid,
          initialName: seed.fields.payerName == null ? null : displayName(seed.fields.payerName),
          network: seed.fields.network == null ? null : networkLabel(seed.fields.network!.id),
          tidUnclear: seed.tidUnclear,
          debugText: seed.debugText,
          onBack: seed.parent != null && _outcome != null
              ? () => setState(() => _phase = _Phase.verdict)
              : widget.onFinish,
          onSubmit: _onReview,
        );

      case _Phase.verdict:
        final o = _outcome!;
        final settings = ref.watch(settingsProvider).value ?? AppSettings.defaults;
        final plan = ref.watch(planProvider).value;
        final left = plan?.freeChecksLeft ?? 0;
        final canEdit = o.check.status == CheckStatus.open;
        return VerdictScreen(
          data: buildVerdictData(o, settings),
          onAction: _onAction,
          security: ref.read(screenSecurityProvider),
          onEditDetails: canEdit ? () => _edit(o) : null,
          editLabel: (plan?.isPro ?? true)
              ? 'Edit details'
              : 'Editing starts a new check ($left left this week)',
        );

      case _Phase.confirmed:
        final o = _outcome!;
        final next = widget.nextSource;
        return OrderConfirmedScreen(
          amountPaisa: o.payment?.amountPaisa ?? o.check.receiptAmountPaisa ?? 0,
          payerName: displayName(o.payment?.senderName ?? o.check.receiptPayerName),
          orderNote: o.check.orderNote,
          confirmedAt: ref.read(trustedClockProvider).nowMillis(),
          transactionId: o.check.receiptTid,
          onNext: next == null ? widget.onFinish : () => _start(next),
          onHome: widget.onFinish,
        );

      case _Phase.message:
        return ScreenFrame(
          title: 'PaidCheck',
          actions: [AppButton(label: 'Close', onPressed: widget.onFinish)],
          children: [
            const SizedBox(height: 40),
            Text(_message, style: AppText.h2),
          ],
        );
    }
  }
}
