import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/rules_validator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RulesValidator (§16 M1 item 6)', () {
    test('notification_rules and receipt_rules validate successfully', () async {
      final result = await RulesValidator.validateRules();
      expect(result.isValid, true, reason: result.errorMessage);
      expect(result.notificationPackagesCount, 6);
      expect(result.receiptNetworksCount, 6);
    });
  });
}
