import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/bridge/inbox_port.dart';
import 'package:paidcheck/ledger/inbox_ingestor.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PaidCheckDatabase db;
  late InboxIngestor ingestor;
  late LedgerRepository ledger;
  final List<int> acknowledgedIds = [];
  List<Map<String, dynamic>> mockInboxRows = [];

  setUp(() {
    db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    ledger = DriftLedgerRepository(db);
    ingestor = InboxIngestor(inbox: const ChannelInboxPort(), ledger: ledger);
    acknowledgedIds.clear();
    mockInboxRows.clear();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.paidcheck/bridge'),
      (MethodCall call) async {
        if (call.method == 'drainInbox') {
          return mockInboxRows;
        } else if (call.method == 'ackInbox') {
          final ids = (call.arguments as List<dynamic>).cast<int>();
          acknowledgedIds.addAll(ids);
          return null;
        }
        return null;
      },
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('InboxIngestor (§7.4)', () {
    test('drains inbox into ledger and acks rows', () async {
      mockInboxRows = [
        {
          'id': 1,
          'source_package': 'com.techlogix.mobilinkcustomer',
          'network': 'jazzcash',
          'amount_raw': '1,500.00',
          'transaction_id': 'ABC123456789',
          'sender_name': 'Ahmed Khan',
          'sender_digits': '03001234567',
          'received_at': 1700000000000,
          'rule_id': 'jc_incoming_v1',
        },
        {
          'id': 2,
          'source_package': 'com.easypaisa.easypaisa',
          'network': 'easypaisa',
          'amount_raw': '3,200.50',
          'transaction_id': 'EP9876543210',
          'sender_name': 'Bilal Hussain',
          'sender_digits': '03451234567',
          'received_at': 1700000001000,
          'rule_id': 'ep_incoming_v1',
        },
      ];

      final count = await ingestor.drain();
      expect(count, 2);
      expect(acknowledgedIds, [1, 2]);

      final payments = await ledger.all();
      expect(payments.length, 2);

      final p1 = payments.firstWhere((p) => p.transactionId == 'ABC123456789');
      expect(p1.amountPaisa, 150000); // Rs 1,500.00 -> 150000 paisa
      expect(p1.senderName, 'ahmed khan'); // normalised (§6.6)
      expect(p1.senderDigits, '03001234567');
      expect(p1.network, PaymentNetwork.jazzcash);
      expect(p1.status, PaymentStatus.unclaimed);
      final keys = (await db.select(db.ledgerPayments).get()).map((r) => r.dedupeKey);
      expect(keys, contains('com.techlogix.mobilinkcustomer|ABC123456789'));
    });

    test('deduplicates identical payments without re-inserting (§6.1, §7.4)', () async {
      mockInboxRows = [
        {
          'id': 1,
          'source_package': 'com.techlogix.mobilinkcustomer',
          'network': 'jazzcash',
          'amount_raw': '1,500.00',
          'transaction_id': 'ABC123456789',
          'sender_name': 'Ahmed Khan',
          'sender_digits': null,
          'received_at': 1700000000000,
          'rule_id': 'jc_incoming_v1',
        },
      ];

      // First drain
      final count1 = await ingestor.drain();
      expect(count1, 1);
      expect(acknowledgedIds, [1]);

      acknowledgedIds.clear();

      // Second drain with same payment (e.g. retry or same notification reposted)
      mockInboxRows = [
        {
          'id': 2,
          'source_package': 'com.techlogix.mobilinkcustomer',
          'network': 'jazzcash',
          'amount_raw': '1,500.00',
          'transaction_id': 'ABC123456789',
          'sender_name': 'Ahmed Khan',
          'sender_digits': null,
          'received_at': 1700000000000,
          'rule_id': 'jc_incoming_v1',
        },
      ];

      final count2 = await ingestor.drain();
      expect(count2, 0); // Duplicate not inserted
      expect(acknowledgedIds, [2]); // But acknowledged to clear inbox

      final allPayments = await ledger.all();
      expect(allPayments.length, 1); // Still exactly one entry
    });

    test('ignores unparseable amount and acks bad row', () async {
      mockInboxRows = [
        {
          'id': 99,
          'source_package': 'com.sadapay.app',
          'network': 'sadapay',
          'amount_raw': 'not_an_amount',
          'transaction_id': 'FAIL1',
          'sender_name': 'Test',
          'sender_digits': null,
          'received_at': 1700000000000,
          'rule_id': 'test',
        },
      ];

      final count = await ingestor.drain();
      expect(count, 0);
      expect(acknowledgedIds, [99]); // Bad row cleared

      final payments = await ledger.all();
      expect(payments.isEmpty, true);
    });
  });
}
