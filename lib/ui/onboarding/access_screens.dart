/// Onboarding pages O6-O7: notification access and the wallet apps to listen to.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/allowlist.dart';
import '../kit/kit.dart';
import 'onboarding_widgets.dart';

// ───────── O6 · Notification access ─────────

class NotificationAccessScreen extends StatelessWidget {
  final bool enabled;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;

  /// Opens PaidCheck's App info, where "Allow restricted settings" lives.
  final VoidCallback? onOpenAppInfo;
  final VoidCallback onContinue;

  const NotificationAccessScreen({
    super.key,
    required this.enabled,
    required this.onBack,
    required this.onOpenSettings,
    this.onOpenAppInfo,
    required this.onContinue,
  });

  static const restrictedHint =
      'Switch greyed out, or "Restricted setting" shown? Open App info, tap ⋮ at the top right, '
      'choose "Allow restricted settings", then turn access on. Android does this for apps installed '
      'outside the Play Store.';

  @override
  Widget build(BuildContext context) {
    const steps = ['Tap Open settings', 'Find PaidCheck in the list', 'Turn it on, then come back'];

    return ScreenFrame(
      background: AppColors.surface,
      onBack: onBack,
      actions: [
        if (enabled)
          AppButton(label: 'Continue', onPressed: onContinue)
        else ...[
          AppButton(label: 'Open settings', onPressed: onOpenSettings),
          AppButton(label: 'I turned it on', kind: AppButtonKind.ghost, onPressed: onContinue),
        ],
      ],
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Notification read, reply & control',
                style: AppText.caption.copyWith(color: AppColors.textTertiary),
              ),
              const SizedBox(height: 8),
              _AppSwitchRow(name: 'PaidCheck', on: enabled, strong: true),
              const SizedBox(height: 6),
              const Opacity(opacity: 0.5, child: _AppSwitchRow(name: 'Other app', on: false)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Allow notification access', style: AppText.display),
        const SizedBox(height: 10),
        Text(
          'This is how PaidCheck sees payments arrive. Android shows a warning — that is normal for this permission.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (enabled)
          const NoteBanner(
            'Access is on. PaidCheck can now see payments arrive.',
            icon: LucideIcons.circleCheck,
            tone: NoteTone.success,
          )
        else
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(LucideIcons.chevronRight, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 12),
                  Text(s, style: AppText.small),
                ],
              ),
            ),
        if (!enabled) ...[
          const SizedBox(height: 12),
          const NoteBanner(
            NotificationAccessScreen.restrictedHint,
            icon: LucideIcons.lock,
            tone: NoteTone.warning,
          ),
          if (onOpenAppInfo != null) ...[
            const SizedBox(height: 8),
            AppButton(
              label: 'Open App info',
              kind: AppButtonKind.secondary,
              icon: LucideIcons.settings,
              onPressed: onOpenAppInfo,
            ),
          ],
        ],
      ],
    );
  }
}

class _AppSwitchRow extends StatelessWidget {
  final String name;
  final bool on;
  final bool strong;

  const _AppSwitchRow({required this.name, required this.on, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          strong
              ? const LogoTile(size: 32, background: AppColors.ink900, foreground: Colors.white)
              : Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.subtle,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: AppText.bodyMedium)),
          IgnorePointer(
            child: AppToggle(value: on, onChanged: (_) {}),
          ),
        ],
      ),
    );
  }
}

// ───────── O7 · Choose wallet apps ─────────

class ChooseWalletAppsScreen extends StatelessWidget {
  final List<WalletApp> apps;
  final Set<String> selected;
  final VoidCallback onBack;
  final void Function(String package, bool on) onToggle;
  final VoidCallback onContinue;

  const ChooseWalletAppsScreen({
    super.key,
    required this.apps,
    required this.selected,
    required this.onBack,
    required this.onToggle,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final installed = apps.where((a) => a.installed).toList();
    final missing = apps.where((a) => !a.installed).toList();
    final n = installed.where((a) => selected.contains(a.package)).length;

    return ScreenFrame(
      onBack: onBack,
      actions: [
        AppButton(
          label: n == 0 ? 'Continue' : 'Continue · $n ${n == 1 ? 'app' : 'apps'}',
          onPressed: onContinue,
        ),
      ],
      children: [
        Text('Which apps receive payments?', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          'PaidCheck only listens to the apps you tick.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (installed.isEmpty)
          const NoteBanner(
            'No supported wallet or bank apps found on this phone yet. You can add them later in Settings.',
          )
        else
          ListGroup(
            children: [
              for (final a in installed)
                ListRow(
                  lead: RowLead.initials(a.initials),
                  title: a.name,
                  subtitle: 'Installed',
                  trailing: AppCheckbox(
                    value: selected.contains(a.package),
                    onChanged: (v) => onToggle(a.package, v),
                  ),
                  onTap: () => onToggle(a.package, !selected.contains(a.package)),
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
                  subtitle: 'Install it to listen for ${a.name.split(' ').first} alerts',
                  dim: true,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
