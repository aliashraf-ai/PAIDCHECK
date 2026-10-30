/// The things a Settings row does when tapped: change the PIN, rename the shop,
/// pick the language, open the privacy policy.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_links.dart';
import '../../state/providers.dart';
import '../kit/kit.dart';
import '../onboarding/create_pin_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import 'shop_name_dialog.dart';

Future<void> changeOwnerPin(BuildContext context, WidgetRef ref) async {
  final ok = await showOwnerPinSheet(context, message: 'Enter your current PIN to set a new one.');
  if (!ok || !context.mounted) return;
  final pin = ref.read(pinServiceProvider);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (ctx) => CreatePinScreen(
        onBack: () => Navigator.of(ctx).pop(),
        onCreated: (newPin) async {
          await pin.setPin(newPin);
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
            ScaffoldMessenger.of(ctx)
                .showSnackBar(const SnackBar(content: Text('Owner PIN changed')));
          }
        },
      ),
    ),
  );
}

Future<void> editShopName(BuildContext context, WidgetRef ref, String current) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => ShopNameDialog(current: current),
  );
  if (name != null && name.trim().isNotEmpty) {
    await ref.read(settingsProvider.notifier).setShopName(name);
  }
}

Future<void> pickLanguage(BuildContext context, WidgetRef ref, String current) async {
  final code = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Language', style: AppText.h2),
            const SizedBox(height: 4),
            Text(
              'Urdu covers the verdict screens, the Pro page and the free-checks message.',
              style: AppText.small.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            RadioCard(
              selected: current == 'en',
              title: 'English',
              onTap: () => Navigator.pop(ctx, 'en'),
            ),
            const SizedBox(height: 10),
            RadioCard(
              selected: current == 'ur',
              title: 'اردو',
              onTap: () => Navigator.pop(ctx, 'ur'),
            ),
          ],
        ),
      ),
    ),
  );
  if (code != null) await ref.read(settingsProvider.notifier).setLanguage(code);
}

/// Opens the published privacy policy, or says it isn't published yet.
Future<void> openPrivacyPolicy(BuildContext context) async {
  final ok = await openLink(AppLinks.privacyPolicy);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("The privacy policy link isn't published yet.")));
  }
}
