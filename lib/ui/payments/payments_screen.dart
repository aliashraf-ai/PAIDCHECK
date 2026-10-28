import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../../core/models/models.dart';
import '../kit/kit.dart';

/// Payments (L3): the ledger. Pro sees every row; the free plan sees only
/// today's total and count and rows are not even built (§10.2 item 9).
class PaymentsScreen extends ConsumerStatefulWidget {
  final VoidCallback onUpgrade;

  const PaymentsScreen({super.key, required this.onUpgrade});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  static const _filters = ['All', 'Not linked', 'Linked', 'Confirmed'];
  int _filter = 0;

  bool _matches(LedgerPayment p) => switch (_filter) {
        1 => p.status == PaymentStatus.unclaimed,
        2 => p.status == PaymentStatus.claimed,
        3 => p.status == PaymentStatus.fulfilled,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final payments = ref.watch(paymentsProvider).asData?.value ?? const [];
    final isPro = ref.watch(planProvider).asData?.value.isPro ?? false;

    final now = DateTime.now();
    final today = payments.where((p) {
      final d = toLocalDisplay(p.receivedAt);
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();
    final totalToday = today.fold<int>(0, (s, p) => s + p.amountPaisa);
    final linked = today.where((p) => p.status != PaymentStatus.unclaimed).length;

    final shown = payments.where(_matches).toList();

    // FLAG_SECURE while payments are on screen (PRD 10.2 item 9). Rows are
    // rendered only for Pro: the free plan sees the total and a locked card.
    return SecureScope(child: Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppBarRow(title: 'Payments', large: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, 4, AppSpacing.screen, 12),
              child: _TotalCard(
                total: totalToday,
                count: today.length,
                linked: linked,
              ),
            ),
            if (isPro) ...[
              FilterChips(
                labels: _filters,
                selected: _filter,
                onChanged: (i) => setState(() => _filter = i),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: shown.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            payments.isEmpty
                                ? 'Payments that arrive on this phone will show up here.'
                                : 'No payments in this filter.',
                            textAlign: TextAlign.center,
                            style: AppText.body.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen, 0, AppSpacing.screen, 16),
                        children: [
                          ListGroup(
                            children: [
                              for (final p in shown) _PaymentRow(payment: p),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(LucideIcons.eyeOff, size: 14, color: AppColors.textTertiary),
                              const SizedBox(width: 6),
                              Text(
                                'Only amount, ID, sender and time are kept',
                                style: AppText.small.copyWith(color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: _LockedCard(onUpgrade: widget.onUpgrade),
              ),
          ],
        ),
      ),
    ));
  }
}

class _TotalCard extends StatelessWidget {
  final int total;
  final int count;
  final int linked;

  const _TotalCard({required this.total, required this.count, required this.linked});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.ink900,
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: const [
          BoxShadow(color: Color(0x290E1525), offset: Offset(0, 8), blurRadius: 20),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Received today',
            style: AppText.small.copyWith(color: Colors.white.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 2),
          Text(formatRs(total), style: AppText.display.copyWith(color: Colors.white)),
          const SizedBox(height: 2),
          Text(
            '$count ${count == 1 ? 'payment' : 'payments'} · $linked linked to orders',
            style: AppText.small.copyWith(color: Colors.white.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }
}

class _LockedCard extends StatelessWidget {
  final VoidCallback onUpgrade;

  const _LockedCard({required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.goldTint,
      side: const BorderSide(color: AppColors.gold),
      shadow: false,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
            child: const Icon(LucideIcons.lock, size: 22, color: AppColors.ink900),
          ),
          const SizedBox(height: 12),
          Text('See every payment with Pro', style: AppText.h2, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            "Free plan shows today's total and count only.",
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          AppButton(label: 'See Pro', onPressed: onUpgrade),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final LedgerPayment payment;

  const _PaymentRow({required this.payment});

  @override
  Widget build(BuildContext context) {
    final name = displayName(payment.senderName);
    return ListRow(
      lead: RowLead.initials(RowLead.initialsOf(name)),
      title: name,
      subtitle: '${networkLabel(payment.network.toDbString())} · ${formatClock(payment.receivedAt)}',
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatRs(payment.amountPaisa), style: AppText.bodyMedium),
          const SizedBox(height: 2),
          StatusChip.payment(payment.status),
        ],
      ),
    );
  }
}
