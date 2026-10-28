import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../../bridge/paidcheck_channel.dart';
import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';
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

    final stats = _Stats.from(payments, checks);
    final attention = checks
        .map(CheckView.fromCheck)
        .where((c) => c.needsAction)
        .take(4)
        .toList();

    return ScreenFrame(
      children: [
        _Header(
          shopName: settings?.shopName ?? AppSettings.defaults.shopName,
          onBell: onSeeAll,
        ),
        const SizedBox(height: 12),
        if (listening) ...[
          if (health != null) _ListeningPill(lastPaymentSeenAt: health.lastPaymentSeenAt),
          const SilentWalletHint(),
          const SizedBox(height: 14),
          _CheckCard(onPickGallery: onPickGallery),
          const SizedBox(height: 12),
          _StatTiles(stats: stats),
          if (attention.isNotEmpty) ...[
            SectionHeader('Needs attention', action: 'See all', onAction: onSeeAll),
            ListGroup(
              children: [
                for (final c in attention)
                  _AttentionRow(check: c, onTap: () => onOpenCheck(c)),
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
          _NotListeningCard(
            accessOn: health.accessOn,
            onFix: () async {
              await PaidCheckBridge.openListenerSettings();
              ref.invalidate(listenerHealthProvider);
            },
          ),
          const SizedBox(height: 12),
          _CheckCard(onPickGallery: null, disabled: true),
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
          _PlanLine(plan: plan, onUpgrade: onUpgrade),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Stats {
  final int confirmedToday;
  final int receivedTodayPaisa;
  final int needAction;

  const _Stats(this.confirmedToday, this.receivedTodayPaisa, this.needAction);

  factory _Stats.from(
    List<LedgerPayment> payments,
    List<ScreenshotCheck> checks,
  ) {
    final now = DateTime.now();
    bool today(int ms) {
      final d = toLocalDisplay(ms);
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }

    return _Stats(
      checks
          .where((c) => c.status == CheckStatus.fulfilled && today(c.createdAt))
          .length,
      payments
          .where((p) => today(p.receivedAt))
          .fold(0, (sum, p) => sum + p.amountPaisa),
      checks.where((c) => CheckView.fromCheck(c).needsAction).length,
    );
  }
}

class _Header extends StatelessWidget {
  final String shopName;
  final VoidCallback onBell;

  const _Header({required this.shopName, required this.onBell});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.ink900,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(LucideIcons.receiptText, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                shopName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title,
              ),
              Text(
                'Business phone',
                style: AppText.caption.copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
        ),
        RoundIconButton(
          icon: LucideIcons.bell,
          tooltip: 'Needs attention',
          onPressed: onBell,
        ),
      ],
    );
  }
}

class _ListeningPill extends StatelessWidget {
  final int lastPaymentSeenAt;

  const _ListeningPill({required this.lastPaymentSeenAt});

  @override
  Widget build(BuildContext context) {
    final text = lastPaymentSeenAt > 0
        ? 'Listening · last payment ${formatRelative(lastPaymentSeenAt)}'
        : 'Listening · no payments yet';
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: text,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.verifiedTint,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.verified,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  style: AppText.smallMedium.copyWith(color: AppColors.verified),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotListeningCard extends StatelessWidget {
  final VoidCallback onFix;

  /// Access is still on in settings, but Android stopped the service and a
  /// rebind did not bring it back.
  final bool accessOn;

  const _NotListeningCard({required this.onFix, required this.accessOn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.noneTint,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.triangleAlert, size: 20, color: AppColors.none),
              const SizedBox(width: 10),
              Expanded(child: Text("PaidCheck isn't listening", style: AppText.title)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            accessOn
                ? 'Android stopped PaidCheck from listening and it could not restart. '
                    'Open the settings, switch PaidCheck off and on again. New payments '
                    "aren't being recorded until then."
                : "Notification access was turned off, so new payments aren't being "
                    "recorded. Checks may wrongly say 'No payment found'.",
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: accessOn ? 'Open notification settings' : 'Turn access back on',
            onPressed: onFix,
          ),
        ],
      ),
    );
  }
}

class _CheckCard extends StatelessWidget {
  final VoidCallback? onPickGallery;
  final bool disabled;

  const _CheckCard({required this.onPickGallery, this.disabled = false});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.card + 4),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.ink700, AppColors.ink900],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x290E1525),
              offset: Offset(0, 8),
              blurRadius: 20,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(LucideIcons.scanLine, size: 22, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Check a payment',
                        style: AppText.h2.copyWith(color: Colors.white),
                      ),
                      Text(
                        'Share the screenshot from WhatsApp',
                        style: AppText.small.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppButton(
              label: 'Pick from gallery',
              icon: LucideIcons.image,
              kind: AppButtonKind.light,
              onPressed: onPickGallery,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTiles extends StatelessWidget {
  final _Stats stats;

  const _StatTiles({required this.stats});

  @override
  Widget build(BuildContext context) {
    Widget tile(String value, String label, Color color) => Expanded(
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            shadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppText.h2.copyWith(color: color),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppText.small.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tile('${stats.confirmedToday}', 'Confirmed today', AppColors.verified),
          const SizedBox(width: 8),
          tile(
            formatRsCompact(stats.receivedTodayPaisa),
            'Received',
            AppColors.textPrimary,
          ),
          const SizedBox(width: 8),
          tile(
            '${stats.needAction}',
            'Need action',
            stats.needAction > 0 ? AppColors.conflict : AppColors.textPrimary,
          ),
        ],
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  final CheckView check;
  final VoidCallback onTap;

  const _AttentionRow({required this.check, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (title, icon, color, tint) = switch ((check.status, check.verdict)) {
      (CheckStatus.frozen, _) || (_, VerdictCode.conflictAlreadyClaimed) => (
          'Two orders, one payment',
          LucideIcons.lock,
          AppColors.conflict,
          AppColors.conflictTint,
        ),
      (_, VerdictCode.multipleCandidates) => (
          '2 payments look the same',
          LucideIcons.layers,
          AppColors.multiple,
          AppColors.multipleTint,
        ),
      (CheckStatus.claimed, _) => (
          'Linked — not confirmed yet',
          LucideIcons.link,
          AppColors.likely,
          AppColors.likelyTint,
        ),
      _ => (
          'Waiting for payment',
          LucideIcons.searchX,
          AppColors.none,
          AppColors.noneTint,
        ),
    };

    final who = displayName(check.name, fallback: 'Unknown sender');
    final amount = check.amountPaisa == null ? '' : ' · ${formatRs(check.amountPaisa!)}';

    return ListRow(
      onTap: onTap,
      lead: RowLead.icon(icon, color: color, tint: tint),
      title: title,
      subtitle: '$who$amount',
      trailing: StatusChip.check(check.status),
    );
  }
}

class _PlanLine extends StatelessWidget {
  final PlanInfo plan;
  final VoidCallback onUpgrade;

  const _PlanLine({required this.plan, required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${plan.freeChecksLeft} of ${plan.freeChecksTotal} free checks left this week',
              style: AppText.small.copyWith(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: onUpgrade,
            style: TextButton.styleFrom(
              minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
              foregroundColor: AppColors.ink900,
            ),
            child: Text('Upgrade', style: AppText.smallMedium.copyWith(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
