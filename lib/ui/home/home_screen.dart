import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';
import 'home_attention.dart';
import 'home_cards.dart';
import 'home_stats.dart';
import 'silent_wallet_hint.dart';

/// Home (H1 / H2): listener health, the one big action, what needs attention.
class HomeScreen extends ConsumerWidget {
  final VoidCallback onPickGallery;
  final ValueChanged<CheckView> onOpenCheck;
  final VoidCallback onSeeAll;
  final VoidCallback onUpgrade;

  const HomeScreen({
    super.key,
    required this.onPickGallery,
    required this.onOpenCheck,
    required this.onSeeAll,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).asData?.value;
    // null while the first check runs (it may wait a moment for a rebind):
    // show no alarm until we know. A refresh keeps the previous answer.
    final health = ref.watch(listenerHealthProvider).value;
    final listening = health == null || health.enabled;
    final plan = ref.watch(planProvider).asData?.value;
    final payments = ref.watch(paymentsProvider).asData?.value ?? const [];
    final checks = ref.watch(checksProvider).asData?.value ?? const [];

    final stats = HomeStats.from(payments, checks);
    final attention = checks.map(CheckView.fromCheck).where((c) => c.needsAction).take(4).toList();

    return ScreenFrame(
      children: [
        HomeHeader(shopName: settings?.shopName ?? AppSettings.defaults.shopName, onBell: onSeeAll),
        const SizedBox(height: 12),
        if (listening) ...[
          if (health != null) ListeningPill(lastPaymentSeenAt: health.lastPaymentSeenAt),
          const SilentWalletHint(),
          const SizedBox(height: 14),
          CheckCard(onPickGallery: onPickGallery),
          const SizedBox(height: 12),
          StatTiles(stats: stats),
          if (attention.isNotEmpty) ...[
            SectionHeader('Needs attention', action: 'See all', onAction: onSeeAll),
            ListGroup(
              children: [
                for (final c in attention) AttentionRow(check: c, onTap: () => onOpenCheck(c)),
              ],
            ),
          ] else ...[
            const SizedBox(height: 16),
            const NoteBanner(
              'Nothing needs attention. New checks and payments show up here.',
              icon: LucideIcons.circleCheck,
              tone: NoteTone.success,
            ),
          ],
        ] else ...[
          NotListeningCard(
            accessOn: health.accessOn,
            onFix: () async {
              await ref.read(listenerAccessProvider).openSettings();
              ref.invalidate(listenerHealthProvider);
            },
          ),
          const SizedBox(height: 12),
          CheckCard(onPickGallery: null, disabled: true),
          if (health.lastPaymentSeenAt > 0) ...[
            const SizedBox(height: 12),
            NoteBanner(
              'Last payment recorded ${formatRelative(health.lastPaymentSeenAt)}. '
              'Fix access first, then recheck any open orders.',
            ),
          ],
        ],
        if (plan != null && !plan.isPro) ...[
          const SizedBox(height: 16),
          PlanLine(plan: plan, onUpgrade: onUpgrade),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}
