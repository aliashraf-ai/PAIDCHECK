/// Onboarding page O8: keep PaidCheck running (the phone-specific battery steps).
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';
import 'battery_guide.dart';

class BatteryScreen extends StatelessWidget {
  final BatteryGuide guide;
  final bool detected;
  final List<bool> done;
  final VoidCallback onBack;
  final ValueChanged<int> onToggle;
  final VoidCallback onOpenSettings;
  final VoidCallback onContinue;

  const BatteryScreen({
    super.key,
    required this.guide,
    required this.detected,
    required this.done,
    required this.onBack,
    required this.onToggle,
    required this.onOpenSettings,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      onBack: onBack,
      actions: [
        AppButton(label: 'Open battery settings', onPressed: onOpenSettings),
        AppButton(
          label: done.every((d) => d) ? 'Continue' : "I've done all three",
          kind: AppButtonKind.ghost,
          onPressed: onContinue,
        ),
      ],
      children: [
        if (detected)
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip.neutral(
              '${guide.brand} phone detected',
              icon: LucideIcons.smartphone,
            ),
          ),
        const SizedBox(height: 10),
        Text('Keep PaidCheck running', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          '${guide.reason} Three quick changes stop missed payments.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ListGroup(
          children: [
            for (var i = 0; i < guide.steps.length; i++)
              ListRow(
                lead: RowLead.icon(
                  i == 2 ? LucideIcons.lock : LucideIcons.batteryCharging,
                  color: AppColors.textSecondary,
                ),
                title: guide.steps[i].$1,
                subtitle: guide.steps[i].$2,
                trailing: done[i]
                    ? Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.verified,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(LucideIcons.check, size: 14, color: Colors.white),
                      )
                    : const StatusChip(
                        label: 'To do',
                        color: AppColors.multiple,
                        tint: AppColors.multipleTint,
                      ),
                onTap: () => onToggle(i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const NoteBanner(
          'If PaidCheck stops listening, the home screen will warn you straight away.',
        ),
      ],
    );
  }
}
