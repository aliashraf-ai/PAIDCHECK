/// Payment Investigator: an agent that looks into a check that did not clear.
///
/// It only reads. It never changes a verdict, claims a payment or confirms an
/// order. Tool results that leave the phone carry no names, amounts or TIDs.
library;

import '../check/check_evaluator.dart';
import '../core/models/models.dart';

enum AgentAction {
  verifyInBankApp('Open your wallet or bank app and verify it yourself'),
  askBuyer('Ask the buyer for the transaction ID or a new screenshot'),
  checkAgain('A payment may match now. Use Check again'),
  wait('Wait a few minutes for the notification, then check again'),
  doNotDispatch('Do not send the order for this screenshot');

  const AgentAction(this.label);
  final String label;
}

class Investigation {
  const Investigation(this.steps, this.action, this.reason, this.buyerMessage);
  final List<String> steps;
  final AgentAction action;
  final String reason;
  final String? buyerMessage;
}

/// Chooses the next tool. Returns the tool name and its arguments, or null.
/// A planner error whose text is safe to show on screen.
class PlannerFailure implements Exception {
  const PlannerFailure(this.why);
  final String why;
}

abstract interface class AgentPlanner {
  Future<(String, Map<String, Object?>)?> next(
      String caseSummary, List<(String, Map<String, Object?>, Map<String, Object?>)> done);
}

class Investigator {
  Investigator({
    required this.ledger,
    required this.gaps,
    required this.settings,
    required this.evaluator,
  });

  final LedgerRepository ledger;
  final TrackingGapRepository gaps;
  final SettingsRepository settings;
  final CheckEvaluator evaluator;

  static const _minute = 60 * 1000;

  Future<Investigation> run(ScreenshotCheck check,
      {required int now, AgentPlanner? planner}) async {
    final facts = <String, Map<String, Object?>>{};
    final steps = <String>[];

    Future<Map<String, Object?>> call(String name) async {
      final result = switch (name) {
        'check_tracking' => await _tracking(check),
        'find_near_payments' => await _nearPayments(check),
        'recheck' => await _recheck(check, now),
        _ => <String, Object?>{'error': 'unknown tool'},
      };
      facts[name] = result;
      steps.add('$name: ${result.entries.map((e) => '${e.key}=${e.value}').join(', ')}');
      return result;
    }

    if (planner != null) {
      final done = <(String, Map<String, Object?>, Map<String, Object?>)>[];
      final summary = 'verdict=${check.verdict.code}, reason=${check.verdictReason?.code}, '
          'minutes_since_check=${(now - check.createdAt) ~/ _minute}';
      try {
        for (var i = 0; i < 6; i++) {
          final choice = await planner.next(summary, done);
          if (choice == null) break;
          final (name, args) = choice;
          if (name == 'finish') {
            final action = AgentAction.values
                .where((a) => a.name == args['action'])
                .firstOrNull;
            if (action == null) break;
            return _finish(check, steps, action, '${args['reason'] ?? ''}');
          }
          done.add((name, args, await call(name)));
        }
        steps.add('Model did not finish. Using on-device rules.');
      } on PlannerFailure catch (e) {
        steps.add('Model unreachable (${e.why}). Using on-device rules.');
      } catch (e) {
        // Type only: other errors can echo request values.
        steps.add('Model unreachable (${e.runtimeType}). Using on-device rules.');
      }
    }

    // On-device fallback: fixed order, no network.
    final tracking = facts['check_tracking'] ?? await call('check_tracking');
    final near = facts['find_near_payments'] ?? await call('find_near_payments');
    final again = facts['recheck'] ?? await call('recheck');

    if (again['would_clear'] == true) {
      return _finish(check, steps, AgentAction.checkAgain, 'A fresh check now finds a match.');
    }
    if (tracking['tracking_was_down'] == true) {
      return _finish(check, steps, AgentAction.verifyInBankApp,
          'Notification tracking was down around that time.');
    }
    if ((near['same_amount'] as int? ?? 0) > 0) {
      return _finish(check, steps, AgentAction.verifyInBankApp,
          'An unused payment has the same amount, but it did not match fully.');
    }
    if (now - check.createdAt < 10 * _minute) {
      return _finish(check, steps, AgentAction.wait, 'The notification may still arrive.');
    }
    return _finish(check, steps, AgentAction.askBuyer, 'No unused payment has this amount.');
  }

  Investigation _finish(
      ScreenshotCheck check, List<String> steps, AgentAction action, String reason) {
    // Hard rule: a reused receipt is never softened by the model.
    final reused = check.verdict == VerdictCode.receiptAlreadyFulfilled;
    final chosen = reused ? AgentAction.doNotDispatch : action;
    final message = chosen == AgentAction.askBuyer
        ? 'Assalam o alaikum, we could not confirm your payment yet. Please send the '
            'transaction ID or the original receipt screenshot. Thank you.'
        : null;
    return Investigation(
        steps, chosen, reused ? 'This receipt was already used.' : reason, message);
  }

  Future<Map<String, Object?>> _tracking(ScreenshotCheck check) async {
    final window = (await settings.load()).toMatcherSettings().windowMs;
    final at = check.receiptTime ?? check.createdAt;
    final down = (await gaps.all()).any((g) => g.overlaps(at - window, at + window));
    return {'tracking_was_down': down, 'receipt_time_readable': check.receiptTime != null};
  }

  Future<Map<String, Object?>> _nearPayments(ScreenshotCheck check) async {
    final unused =
        (await ledger.all()).where((p) => p.status == PaymentStatus.unclaimed);
    final sameAmount =
        unused.where((p) => p.amountPaisa == check.receiptAmountPaisa).toList();
    return {
      'same_amount': sameAmount.length,
      'same_amount_and_name': sameAmount
          .where((p) => p.senderName != null && p.senderName == check.receiptPayerName)
          .length,
      'amount_readable': check.receiptAmountPaisa != null,
    };
  }

  Future<Map<String, Object?>> _recheck(ScreenshotCheck check, int now) async {
    final verdict = await evaluator.run(
        CheckEvaluator.fieldsOf(check), check.imageSha256,
        selfCheckId: check.id, now: now);
    return {
      'verdict_now': verdict.code.code,
      'would_clear': verdict.code == VerdictCode.verifiedMatch ||
          verdict.code == VerdictCode.likelyMatch,
    };
  }
}
