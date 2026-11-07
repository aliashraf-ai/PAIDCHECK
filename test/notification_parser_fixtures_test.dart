import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/rules_shape.dart';
import 'package:paidcheck/matcher/matcher.dart';

/// `must_contain_any` / `must_not_contain_any` of a rule, as the parsers apply them.
bool _conditionsHold(Map<String, dynamic> rule, String combined) {
  final lower = combined.toLowerCase();
  final mustContain = rule['must_contain_any'] as List<dynamic>? ?? const [];
  final mustNot = rule['must_not_contain_any'] as List<dynamic>? ?? const [];
  return (mustContain.isEmpty || mustContain.any((t) => lower.contains(t.toString().toLowerCase()))) &&
      !mustNot.any((t) => lower.contains(t.toString().toLowerCase()));
}

void main() {
  group('Notification Rules Fixtures (§7.3, §15.1)', () {
    late Map<String, dynamic> rules;

    setUpAll(() {
      final file = File('assets/rules/notification_rules.json');
      rules = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    });

    test('all notification fixtures match expectations against rules', () {
      final fixturesDir = Directory('test/fixtures/notifications');
      final fixtureFiles = fixturesDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('_fixtures.json'))
          .toList();

      expect(fixtureFiles.isNotEmpty, true);

      final packages = rules['packages'] as Map<String, dynamic>;

      var positiveCount = 0;
      var negativeCount = 0;

      for (final f in fixtureFiles) {
        final list = jsonDecode(f.readAsStringSync()) as List<dynamic>;

        for (final item in list) {
          final fixture = item as Map<String, dynamic>;
          final id = fixture['id'] as String;
          final package = fixture['package'] as String;
          final title = fixture['title'] as String?;
          final text = fixture['text'] as String;
          final expected = fixture['expected'] as Map<String, dynamic>;
          final shouldMatch = expected['should_match'] as bool;

          final combined = '${title != null ? "$title " : ""}$text'.trim();

          final packageRules = packages[package] as Map<String, dynamic>?;
          expect(packageRules, isNotNull, reason: 'Package $package not found in rules for fixture $id');

          final ruleList = packageRules!['rules'] as List<dynamic>;
          Map<String, dynamic>? matchedRule;
          RegExpMatch? regMatch;

          // A reject rule that recognises the notification stops it before any credit rule.
          String? rejectedBy;
          for (final r in ruleList) {
            final ruleMap = r as Map<String, dynamic>;
            if (ruleMap['action'] == 'reject' &&
                _conditionsHold(ruleMap, combined) &&
                compileRulePattern(ruleMap['pattern'] as String).hasMatch(combined)) {
              rejectedBy = ruleMap['id'] as String;
              break;
            }
          }
          expect(rejectedBy, expected['rejected_by'], reason: 'Reject rule mismatch for $id');

          for (final r in rejectedBy != null ? const <dynamic>[] : ruleList) {
            final ruleMap = r as Map<String, dynamic>;
            if (ruleMap['action'] == 'reject') continue;

            // Check must_contain_any
            final mustContain = ruleMap['must_contain_any'] as List<dynamic>?;
            if (mustContain != null && mustContain.isNotEmpty) {
              final found = mustContain.any((term) =>
                  combined.toLowerCase().contains(term.toString().toLowerCase()));
              if (!found) continue;
            }

            // Check must_not_contain_any
            final mustNotContain = ruleMap['must_not_contain_any'] as List<dynamic>?;
            if (mustNotContain != null && mustNotContain.isNotEmpty) {
              final blocked = mustNotContain.any((term) =>
                  combined.toLowerCase().contains(term.toString().toLowerCase()));
              if (blocked) continue;
            }

            var pattern = ruleMap['pattern'] as String;
            if (pattern.startsWith('(?i)')) {
              pattern = pattern.substring(4);
            }
            final regex = RegExp(pattern, caseSensitive: false);
            final m = regex.firstMatch(combined);
            if (m != null) {
              matchedRule = ruleMap;
              regMatch = m;
              break;
            }
          }

          if (shouldMatch) {
            positiveCount++;
            expect(matchedRule, isNotNull, reason: 'Fixture $id ($f) should have matched');
            expect(matchedRule!['id'], expected['rule_id'], reason: 'Rule ID mismatch for $id');

            final amount = regMatch!.namedGroup('amount');
            expect(amount, expected['amount'], reason: 'Amount mismatch for $id');

            if (expected.containsKey('name') && expected['name'] != null) {
              expect(regMatch.namedGroup('name'), expected['name'], reason: 'Name mismatch for $id');
            }
            if (expected.containsKey('tid') && expected['tid'] != null) {
              expect(regMatch.namedGroup('tid'), expected['tid'], reason: 'TID mismatch for $id');
            }
            if (expected.containsKey('digits') && expected['digits'] != null) {
              expect(regMatch.namedGroup('digits'), expected['digits'], reason: 'Digits mismatch for $id');
            }
            if (expected.containsKey('network')) {
              final network = matchedRule['network'] ?? packageRules['network'];
              expect(network, expected['network'], reason: 'Network mismatch for $id');
            }
            // A group the pattern does not define reads as null (Dart throws for an unknown name).
            String? group(String name) =>
                regMatch!.groupNames.contains(name) ? regMatch.namedGroup(name) : null;
            // Fields the notification does not give at all (a NayaPay credit has no TID).
            for (final key in (expected['absent'] as List<dynamic>? ?? const [])) {
              expect(group(key as String), isNull, reason: '$id: $key must be absent');
            }
            // Text that must never end up in any captured field (e.g. the receiving account).
            for (final banned in (expected['must_not_capture'] as List<dynamic>? ?? const [])) {
              for (final name in ['amount', 'name', 'digits', 'tid']) {
                expect(group(name) ?? '', isNot(contains(banned as String)),
                    reason: '$id: $name must not contain $banned');
              }
            }
          } else {
            negativeCount++;
            expect(matchedRule, isNull, reason: 'Negative fixture $id ($f) should NOT match');
          }
        }
      }

      expect(positiveCount, greaterThanOrEqualTo(5));
      expect(negativeCount, greaterThanOrEqualTo(6));
    });

    test('a Raast credit becomes a ledger payment on the Raast rail, and matches a bank receipt by its TID', () {
      final jazz = (rules['packages'] as Map<String, dynamic>)['com.techlogix.mobilinkcustomer'] as Map<String, dynamic>;
      final rule = (jazz['rules'] as List).cast<Map<String, dynamic>>().firstWhere((r) => r['id'] == 'jc_raast_incoming_v1');
      expect(rule['status'], 'VERIFIED');

      final m = compileRulePattern(rule['pattern'] as String).firstMatch(
        'Raast Incoming Payment Rs 5.0 received from Test Sender Name AC ***************123456789 '
        'in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001',
      )!;
      final draft = PaymentDraft.fromNotification(
        sourcePackage: 'com.techlogix.mobilinkcustomer',
        network: rule['network'] as String,
        amountRaw: m.namedGroup('amount')!,
        transactionId: m.namedGroup('tid'),
        senderName: m.namedGroup('name'),
        senderDigits: m.namedGroup('digits'),
        receivedAt: 1000,
        now: 2000,
      )!;
      expect(draft.amountPaisa, 500, reason: '"5.0" is Rs 5.00');
      expect(draft.network, PaymentNetwork.unknown, reason: 'Raast is a rail, not one of the wallets: shown as "Bank transfer"');
      expect((draft.senderName, draft.senderDigits, draft.transactionId), ('test sender name', '123456789', '900000000001'));

      // The sender pays from a bank app, so their receipt is from another known network but carries the Raast TID.
      final payment = LedgerPayment(
        id: 1,
        sourcePackage: draft.sourcePackage,
        network: draft.network,
        amountPaisa: draft.amountPaisa,
        transactionId: draft.transactionId,
        senderName: draft.senderName,
        senderDigits: draft.senderDigits,
        receivedAt: 1000,
      );
      Verdict verdictFor(int amountPaisa) => match(
            receipt: ReceiptFields(network: PaymentNetwork.bankMeezan, tid: '900000000001', amountPaisa: amountPaisa),
            imageSha256: 'x',
            ledger: [payment],
            usedReceipts: const {},
            priorChecks: const [],
            ledgerStartAt: 0,
            now: 2000,
            settings: const MatcherSettings(ceilingPaisa: 500000, windowMs: 900000, lookbackMs: 604800000),
          );
      expect(verdictFor(500).code, VerdictCode.verifiedMatch);
      expect(verdictFor(600).code, VerdictCode.noPaymentFound, reason: 'same TID, different amount: never green');
    });

    test('a wallet with no verified rule is read name-only, so its payment can match but never as Verified', () {
      // What the native parser stores for an unverified package: amount and name, no TID, no digits.
      final nameOnly = LedgerPayment(
        id: 1,
        sourcePackage: 'com.easypaisa.easypaisa',
        network: PaymentNetwork.easypaisa,
        amountPaisa: 250000,
        senderName: 'test sender name',
        receivedAt: 1000,
      );
      final withTid = LedgerPayment(
        id: 1,
        sourcePackage: 'com.techlogix.mobilinkcustomer',
        network: PaymentNetwork.jazzcash,
        amountPaisa: 250000,
        transactionId: 'ABC1234567',
        senderName: 'test sender name',
        receivedAt: 1000,
      );
      Verdict verdictFor(LedgerPayment p, {String? tid, String name = 'test sender name', int amount = 250000}) => match(
            receipt: ReceiptFields(network: p.network, tid: tid, payerName: name, amountPaisa: amount),
            imageSha256: 'x',
            ledger: [p],
            usedReceipts: const {},
            priorChecks: const [],
            ledgerStartAt: 0,
            now: 2000,
            settings: const MatcherSettings(ceilingPaisa: 500000, windowMs: 900000, lookbackMs: 604800000),
          );

      // The buyer's receipt carries a TID the notification never gave: the best outcome is Likely.
      expect(verdictFor(nameOnly, tid: 'ABC1234567').code, VerdictCode.likelyMatch);
      expect(verdictFor(nameOnly).code, VerdictCode.likelyMatch, reason: 'by amount and exact name alone');
      // A different name or amount is no match at all, and a TID cannot make up for it.
      expect(verdictFor(nameOnly, tid: 'ABC1234567', name: 'someone else').code, VerdictCode.noPaymentFound);
      expect(verdictFor(nameOnly, tid: 'ABC1234567', amount: 250001).code, VerdictCode.noPaymentFound);
      // For contrast: the same payment read WITH its TID (a verified reading) is Verified.
      expect(verdictFor(withTid, tid: 'ABC1234567').code, VerdictCode.verifiedMatch);
    });

    test('a NayaPay credit has no TID, so it is matched by amount and exact name, never green', () {
      final naya = (rules['packages'] as Map<String, dynamic>)['com.nayapay.app'] as Map<String, dynamic>;
      final rule = (naya['rules'] as List).cast<Map<String, dynamic>>().firstWhere((r) => r['id'] == 'np_incoming_v2');
      expect(rule['status'], 'VERIFIED');

      final m = compileRulePattern(rule['pattern'] as String).firstMatch(
        'Cha-Ching! \u{1F911} Rs. 3 received from Test Sender Name. Just the kind of notification we like.',
      )!;
      expect(m.groupNames.toSet(), {'amount', 'name'}, reason: 'only amount and sender name are read');
      final draft = PaymentDraft.fromNotification(
        sourcePackage: 'com.nayapay.app',
        network: (rule['network'] ?? naya['network']) as String,
        amountRaw: m.namedGroup('amount')!,
        senderName: m.namedGroup('name'),
        receivedAt: 1000,
        now: 2000,
      )!;
      expect(draft.amountPaisa, 300);
      expect(draft.network, PaymentNetwork.nayapay);
      expect((draft.transactionId, draft.senderDigits, draft.senderName), (null, null, 'test sender name'));

      final payment = LedgerPayment(
        id: 1,
        sourcePackage: draft.sourcePackage,
        network: draft.network,
        amountPaisa: draft.amountPaisa,
        senderName: draft.senderName,
        receivedAt: 1000,
      );
      Verdict verdictFor(String name, int amountPaisa) => match(
            receipt: ReceiptFields(network: PaymentNetwork.bankHbl, payerName: name, amountPaisa: amountPaisa),
            imageSha256: 'x',
            ledger: [payment],
            usedReceipts: const {},
            priorChecks: const [],
            ledgerStartAt: 0,
            now: 2000,
            settings: const MatcherSettings(ceilingPaisa: 500000, windowMs: 900000, lookbackMs: 604800000),
          );
      expect(verdictFor('test sender name', 300).code, VerdictCode.likelyMatch, reason: 'without a TID the best is Likely, not Verified');
      expect(verdictFor('test sender nam', 300).code, VerdictCode.noPaymentFound, reason: 'exact name only, no fuzzy match');
      expect(verdictFor('test sender name', 301).code, VerdictCode.noPaymentFound);
    });
  });
}
