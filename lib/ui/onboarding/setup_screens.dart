/// Onboarding pages O9-O11: business phone checklist and the all-set summary.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';

// ───────── O9 · Business phone setup ─────────

class BusinessPhoneScreen extends StatelessWidget {
  final List<bool> checked;
  final VoidCallback onBack;
  final ValueChanged<int> onToggle;
  final VoidCallback onContinue;

  const BusinessPhoneScreen({
    super.key,
    required this.checked,
    required this.onBack,
    required this.onToggle,
    required this.onContinue,
  });

  static const _items = [
    ('App-lock wallet & bank apps', "Use your phone's App lock"),
    ('Hide sensitive notification content', 'Notifications → Lock screen'),
    ('Use this phone for shop WhatsApp', 'Recommended'),
  ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      onBack: onBack,
      actions: [AppButton(label: 'Continue', onPressed: onContinue)],
      children: [
        Text('Set up the business phone', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          'So your assistant can check payments without ever seeing your money.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ListGroup(
          children: [
            for (var i = 0; i < _items.length; i++)
              ListRow(
                title: _items[i].$1,
                subtitle: _items[i].$2,
                trailing: AppCheckbox(value: checked[i], onChanged: (_) => onToggle(i)),
                onTap: () => onToggle(i),
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const NoteBanner(
          'Your assistant shares screenshots into PaidCheck. They never open your wallet or see your balance.',
          icon: LucideIcons.shieldCheck,
          tone: NoteTone.success,
        ),
      ],
    );
  }
}

// ───────── O11 · You're all set ─────────

class AllSetScreen extends StatelessWidget {
  final bool listening;
  final int walletApps;
  final int batteryDone;
  final int batteryTotal;
  final int startedAt;
  final VoidCallback onFinish;

  const AllSetScreen({
    super.key,
    required this.listening,
    required this.walletApps,
    required this.batteryDone,
    required this.batteryTotal,
    required this.startedAt,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final clock = formatClock(startedAt);
    final batteryOk = batteryDone >= batteryTotal;

    return ScreenFrame(
      background: AppColors.surface,
      crossAxis: CrossAxisAlignment.center,
      actions: [AppButton(label: 'Check your first screenshot', onPressed: onFinish)],
      children: [
        const SizedBox(height: 24),
        Container(
          width: 88,
          height: 88,
          decoration: const BoxDecoration(color: AppColors.verifiedTint, shape: BoxShape.circle),
          child: const Icon(LucideIcons.check, size: 40, color: AppColors.verified),
        ),
        const SizedBox(height: 22),
        Text("You're all set", style: AppText.display),
        const SizedBox(height: 8),
        Text(
          listening
              ? 'Listening since today, $clock.'
              : 'Turn on notification access to start listening.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 22),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            children: [
              KvRow(
                'Listening',
                listening ? 'On' : 'Off',
                valueColor: listening ? AppColors.verified : AppColors.none,
              ),
              KvRow('Wallet apps', '$walletApps ${walletApps == 1 ? 'app' : 'apps'}'),
              const KvRow('Owner PIN', 'Set'),
              KvRow(
                'Battery setup',
                batteryOk ? 'Done' : '$batteryDone of $batteryTotal done',
                valueColor: batteryOk ? AppColors.verified : AppColors.multiple,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NoteBanner("Payments from before $clock will show as 'Sent before setup'."),
        const SizedBox(height: 8),
        const NoteBanner(
          'In the share menu, long-press PaidCheck and tap Pin.',
          icon: LucideIcons.share2,
        ),
      ],
    );
  }
}
