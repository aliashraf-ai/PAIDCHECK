import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../kit/kit.dart';
import '../paywall/license_text.dart';
import '../paywall/subscription_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import 'about_screen.dart';
import 'matching_rules_screen.dart';
import 'privacy_data_screen.dart';
import 'settings_actions.dart';
import 'settings_dev_tools.dart';
import 'wallet_apps_screen.dart';

/// Settings (S1). Anything that changes matching, wallet apps or the PIN
/// asks for the Owner PIN first (§10.2 item 11).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _gated(BuildContext context, String message, WidgetBuilder page) async {
    final ok = await showOwnerPinSheet(context, message: message);
    if (ok && context.mounted) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).asData?.value ?? AppSettings.defaults;
    final plan = ref.watch(planProvider).asData?.value;
    final health = ref.watch(listenerHealthProvider).asData?.value ?? ListenerHealth.off;
    final batteryTodo = ref.watch(batteryOptimisedProvider).asData?.value ?? true;
    final version = ref.watch(appVersionProvider).asData?.value ?? '';
    final apps = ref.watch(walletAppsProvider).asData?.value ?? const [];
    final enabledCount = apps
        .where((a) => a.installed && s.enabledPackages.contains(a.package))
        .length;

    const chevron = Icon(LucideIcons.chevronRight, size: 18, color: AppColors.textTertiary);
    Widget value(String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: AppText.small.copyWith(color: AppColors.textSecondary)),
        const SizedBox(width: 6),
        chevron,
      ],
    );
    Widget chip(Widget c) =>
        Row(mainAxisSize: MainAxisSize.min, children: [c, const SizedBox(width: 6), chevron]);
    void push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    const matchingMessage = 'Changing matching rules is an owner action.';
    void matching() => _gated(context, matchingMessage, (_) => const MatchingRulesScreen());

    final since = s.ledgerStartAt > 0 ? ' · since ${formatShortDate(s.ledgerStartAt)}' : '';

    return ScreenFrame(
      title: 'Settings',
      largeTitle: true,
      children: [
        AppCard(
          onTap: () => editShopName(context, ref, s.shopName),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.ink900,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(LucideIcons.receiptText, size: 22, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.shopName,
                      style: AppText.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Business phone$since',
                      style: AppText.small.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (plan?.isPro ?? false)
                const StatusChip(
                  label: 'Pro',
                  color: AppColors.ink900,
                  tint: AppColors.gold,
                  icon: LucideIcons.crown,
                )
              else
                const StatusChip.neutral('Free'),
            ],
          ),
        ),
        const GroupLabel('Matching'),
        ListGroup(
          children: [
            ListRow(
              title: 'Value limit',
              trailing: value(formatRs(s.ceilingPaisa)),
              onTap: matching,
            ),
            ListRow(
              title: 'Match window',
              trailing: value('${s.matchWindowMinutes} min'),
              onTap: matching,
            ),
            ListRow(
              title: 'Too old to check after',
              trailing: value('${s.lookbackDays} days'),
              onTap: matching,
            ),
          ],
        ),
        const GroupLabel('Listening'),
        ListGroup(
          children: [
            ListRow(
              title: 'Wallet apps',
              trailing: value('$enabledCount on'),
              onTap: () => _gated(
                context,
                'Changing wallet apps is an owner action.',
                (_) => const WalletAppsScreen(),
              ),
            ),
            ListRow(
              title: 'Notification access',
              trailing: chip(
                health.enabled
                    ? const StatusChip(
                        label: 'On',
                        color: AppColors.verified,
                        tint: AppColors.verifiedTint,
                      )
                    : const StatusChip(
                        label: 'Off',
                        color: AppColors.none,
                        tint: AppColors.noneTint,
                      ),
              ),
              onTap: () async {
                await ref.read(listenerAccessProvider).openSettings();
                ref.invalidate(listenerHealthProvider);
              },
            ),
            ListRow(
              title: 'Battery setup',
              trailing: chip(
                batteryTodo
                    ? const StatusChip(
                        label: 'To do',
                        color: AppColors.multiple,
                        tint: AppColors.multipleTint,
                      )
                    : const StatusChip(
                        label: 'Done',
                        color: AppColors.verified,
                        tint: AppColors.verifiedTint,
                      ),
              ),
              onTap: () async {
                await ref.read(phoneSettingsProvider).openBatterySettings();
                ref.invalidate(batteryOptimisedProvider);
              },
            ),
          ],
        ),
        const GroupLabel('App'),
        ListGroup(
          children: [
            ListRow(
              title: 'Owner PIN',
              trailing: value('Change'),
              onTap: () => changeOwnerPin(context, ref),
            ),
            ListRow(
              title: 'Language',
              trailing: value(s.language == 'ur' ? 'اردو' : 'English'),
              onTap: () => pickLanguage(context, ref, s.language),
            ),
            ListRow(
              title: 'License',
              subtitle: describeLicense(plan).detail,
              trailing: value(describeLicense(plan).label),
              onTap: () => push(const SubscriptionScreen()),
            ),
            ListRow(
              title: 'Privacy & data',
              trailing: chevron,
              onTap: () => push(const PrivacyDataScreen()),
            ),
            ListRow(
              title: 'Privacy policy',
              trailing: chevron,
              onTap: () => openPrivacyPolicy(context),
            ),
            ListRow(
              title: 'About',
              trailing: value(version.isEmpty ? 'PaidCheck' : version),
              onTap: () => push(const AboutScreen()),
            ),
          ],
        ),
        if (kDebugMode) const DeveloperToolsGroup(),
        const SizedBox(height: 16),
      ],
    );
  }
}
