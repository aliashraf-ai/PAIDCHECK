import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app_providers.dart';
import '../../bridge/paidcheck_channel.dart';
import '../gallery/design_gallery.dart';
import '../kit/kit.dart';
import '../ledger/ledger_screen.dart';
import '../simulator/notification_simulator_screen.dart';
import '../onboarding/create_pin_screen.dart';
import '../paywall/subscription_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import 'matching_rules_screen.dart';
import 'privacy_data_screen.dart';
import 'wallet_apps_screen.dart';

/// Whether battery exemption is still to do (true) — drives the Battery row.
final batteryOptimisedProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await PaidCheckBridge.isBatteryOptimised();
  } catch (_) {
    return true;
  }
});

/// Settings (S1). Anything that changes matching, wallet apps or the PIN
/// asks for the Owner PIN first (§10.2 item 11).
class SettingsScreen extends ConsumerWidget {
  final VoidCallback onUpgrade;
  final VoidCallback onRestore;

  const SettingsScreen({super.key, required this.onUpgrade, required this.onRestore});

  Future<void> _gated(
    BuildContext context,
    String message,
    WidgetBuilder page,
  ) async {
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
    final apps = ref.watch(walletAppsProvider).asData?.value ?? const [];
    final enabledCount =
        apps.where((a) => a.installed && s.enabledPackages.contains(a.package)).length;

    const chevron = Icon(LucideIcons.chevronRight, size: 18, color: AppColors.textTertiary);
    Widget value(String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: AppText.small.copyWith(color: AppColors.textSecondary)),
            const SizedBox(width: 6),
            chevron,
          ],
        );
    Widget chip(Widget c) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [c, const SizedBox(width: 6), chevron],
        );

    final since = s.ledgerStartAt > 0 ? ' · since ${formatShortDate(s.ledgerStartAt)}' : '';

    return ScreenFrame(
      title: 'Settings',
      largeTitle: true,
      children: [
        AppCard(
          onTap: () => _editShopName(context, ref, s.shopName),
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
                    Text(s.shopName, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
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
              onTap: () => _gated(context, 'Changing matching rules is an owner action.',
                  (_) => const MatchingRulesScreen()),
            ),
            ListRow(
              title: 'Match window',
              trailing: value('${s.matchWindowMinutes} min'),
              onTap: () => _gated(context, 'Changing matching rules is an owner action.',
                  (_) => const MatchingRulesScreen()),
            ),
            ListRow(
              title: 'Too old to check after',
              trailing: value('${s.lookbackDays} days'),
              onTap: () => _gated(context, 'Changing matching rules is an owner action.',
                  (_) => const MatchingRulesScreen()),
            ),
          ],
        ),
        const GroupLabel('Listening'),
        ListGroup(
          children: [
            ListRow(
              title: 'Wallet apps',
              trailing: value('$enabledCount on'),
              onTap: () => _gated(context, 'Changing wallet apps is an owner action.',
                  (_) => const WalletAppsScreen()),
            ),
            ListRow(
              title: 'Notification access',
              trailing: chip(health.enabled
                  ? const StatusChip(
                      label: 'On',
                      color: AppColors.verified,
                      tint: AppColors.verifiedTint,
                    )
                  : const StatusChip(
                      label: 'Off',
                      color: AppColors.none,
                      tint: AppColors.noneTint,
                    )),
              onTap: () async {
                await PaidCheckBridge.openListenerSettings();
                ref.invalidate(listenerHealthProvider);
              },
            ),
            ListRow(
              title: 'Battery setup',
              trailing: chip(batteryTodo
                  ? const StatusChip(
                      label: 'To do',
                      color: AppColors.multiple,
                      tint: AppColors.multipleTint,
                    )
                  : const StatusChip(
                      label: 'Done',
                      color: AppColors.verified,
                      tint: AppColors.verifiedTint,
                    )),
              onTap: () async {
                await PaidCheckBridge.openBatterySettings();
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
              onTap: () => _changePin(context, ref),
            ),
            ListRow(
              title: 'Language',
              trailing: value(s.language == 'ur' ? 'اردو' : 'English'),
              onTap: () => _pickLanguage(context, ref, s.language),
            ),
            ListRow(
              title: 'Subscription',
              trailing: value((plan?.isPro ?? false) ? 'Pro' : 'Free'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => SubscriptionScreen(
                  onUpgrade: onUpgrade,
                  onRestore: onRestore,
                ),
              )),
            ),
            ListRow(
              title: 'Privacy & data',
              trailing: chevron,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const PrivacyDataScreen(),
              )),
            ),
          ],
        ),
        if (kDebugMode) ...[
          const GroupLabel('Developer tools (debug build only)'),
          ListGroup(
            children: [
              ListRow(
                title: 'Design gallery',
                subtitle: 'Every Figma frame with sample data',
                trailing: chevron,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const DesignGallery(),
                )),
              ),
              ListRow(
                title: 'Notification simulator',
                subtitle: 'Post test payment notifications',
                trailing: chevron,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const NotificationSimulatorScreen(),
                )),
              ),
              ListRow(
                title: 'Raw ledger',
                subtitle: 'Unstyled ledger inspector',
                trailing: chevron,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const LedgerScreen(),
                )),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _changePin(BuildContext context, WidgetRef ref) async {
    final ok = await showOwnerPinSheet(
      context,
      message: 'Enter your current PIN to set a new one.',
    );
    if (!ok || !context.mounted) return;
    final pin = ref.read(pinServiceProvider);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => CreatePinScreen(
        onBack: () => Navigator.of(ctx).pop(),
        onCreated: (newPin) async {
          await pin.setPin(newPin);
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
            ScaffoldMessenger.of(ctx).showSnackBar(
              const SnackBar(content: Text('Owner PIN changed')),
            );
          }
        },
      ),
    ));
  }

  Future<void> _editShopName(BuildContext context, WidgetRef ref, String current) async {
    final c = TextEditingController(text: current);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Shop name', style: AppText.h2),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          style: AppText.bodyMedium,
          decoration: const InputDecoration(hintText: 'e.g. Sweet Crumbs'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    c.dispose();
    if (name != null && name.trim().isNotEmpty) {
      await ref.read(settingsProvider.notifier).setShopName(name);
    }
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref, String current) async {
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
}
