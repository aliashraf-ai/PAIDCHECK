import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../../core/allowlist.dart';
import '../kit/kit.dart';

/// Wallet apps (S3): per-app listening switches.
class WalletAppsScreen extends ConsumerWidget {
  const WalletAppsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apps = ref.watch(walletAppsProvider).asData?.value ?? const <WalletApp>[];
    final settings = ref.watch(settingsProvider).asData?.value ?? AppSettings.defaults;
    final enabled = settings.enabledPackages.toSet();

    final installed = apps.where((a) => a.installed).toList();
    final missing = apps.where((a) => !a.installed).toList();

    Future<void> toggle(WalletApp app, bool on) {
      final next = {...enabled};
      on ? next.add(app.package) : next.remove(app.package);
      return ref.read(settingsProvider.notifier).setEnabledPackages(next.toList());
    }

    return ScreenFrame(
      title: 'Wallet apps',
      onBack: () => Navigator.of(context).maybePop(),
      children: [
        Text(
          'PaidCheck only reads payment alerts from apps that are on.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        if (installed.isEmpty)
          const NoteBanner('No supported wallet or bank apps found on this phone.')
        else
          ListGroup(
            children: [
              for (final a in installed)
                ListRow(
                  lead: RowLead.initials(a.initials),
                  title: a.name,
                  subtitle: enabled.contains(a.package) ? 'Listening' : 'Off',
                  trailing: AppToggle(
                    value: enabled.contains(a.package),
                    onChanged: (v) => toggle(a, v),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                ),
            ],
          ),
        if (missing.isNotEmpty) ...[
          const GroupLabel('Not installed'),
          ListGroup(
            children: [
              for (final a in missing)
                ListRow(
                  lead: RowLead.initials(a.initials),
                  title: a.name,
                  subtitle: 'Install to enable',
                  dim: true,
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        const NoteBanner(
          'SMS and messaging apps are always blocked. PaidCheck never reads OTP codes.',
          icon: LucideIcons.shieldCheck,
          tone: NoteTone.success,
        ),
      ],
    );
  }
}
