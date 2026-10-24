import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app_providers.dart';
import '../../bridge/paidcheck_channel.dart';
import '../kit/kit.dart';
import '../verdict/owner_pin_sheet.dart';

/// The promise, word for word (PRD 10.1). One constant so every screen that
/// shows it stays identical.
const privacyPromise =
    'Your payment data never leaves your phone. Only your plan (Pro or free checks) is checked online.';

/// Privacy & data (S6).
class PrivacyDataScreen extends ConsumerWidget {
  const PrivacyDataScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showOwnerPinSheet(
      context,
      message: 'Deleting all data is an owner action.',
    );
    if (!ok || !context.mounted) return;

    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete all PaidCheck data?', style: AppText.h2),
        content: Text(
          'Payments, checks and settings are removed from this phone and '
          "PaidCheck starts setup again. This can't be undone.",
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.none),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (sure != true) return;

    await PaidCheckBridge.setConsent(false);
    await ref.read(databaseProvider).wipeAll();
    await ref.read(pinServiceProvider).clear();
    ref.invalidate(settingsProvider);
    if (context.mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget item(IconData icon, Color color, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: AppText.small)),
            ],
          ),
        );

    return ScreenFrame(
      title: 'Privacy & data',
      onBack: () => Navigator.of(context).maybePop(),
      note: 'Requires owner PIN',
      actions: [
        AppButton(
          label: 'Delete all PaidCheck data',
          kind: AppButtonKind.danger,
          onPressed: () => _delete(context, ref),
        ),
      ],
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kept on this phone', style: AppText.title),
              const SizedBox(height: 6),
              item(LucideIcons.check, AppColors.verified, 'Amount and transaction ID'),
              item(LucideIcons.check, AppColors.verified, 'Sender name and time'),
              item(LucideIcons.check, AppColors.verified, 'Which receipts were already used'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Never kept', style: AppText.title),
              const SizedBox(height: 6),
              item(LucideIcons.x, AppColors.none, 'Balances or full notification text'),
              item(LucideIcons.x, AppColors.none, 'SMS messages and OTP codes'),
              item(LucideIcons.x, AppColors.none, 'Screenshot images (only a fingerprint)'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const NoteBanner(privacyPromise, icon: LucideIcons.eyeOff),
      ],
    );
  }
}
