/// Home numbers: what the three stat tiles show and how they are counted.
library;

import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';

class HomeStats {
  final int confirmedToday;
  final int receivedTodayPaisa;
  final int needAction;

  const HomeStats(this.confirmedToday, this.receivedTodayPaisa, this.needAction);

  factory HomeStats.from(List<LedgerPayment> payments, List<ScreenshotCheck> checks) {
    final now = DateTime.now();
    bool today(int ms) {
      final d = toLocalDisplay(ms);
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }

    return HomeStats(
      checks.where((c) => c.status == CheckStatus.fulfilled && today(c.createdAt)).length,
      payments.where((p) => today(p.receivedAt)).fold(0, (sum, p) => sum + p.amountPaisa),
      checks.where((c) => CheckView.fromCheck(c).needsAction).length,
    );
  }
}

class StatTiles extends StatelessWidget {
  final HomeStats stats;

  const StatTiles({super.key, required this.stats});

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
              child: Text(value, style: AppText.h2.copyWith(color: color)),
            ),
            const SizedBox(height: 2),
            Text(label, style: AppText.small.copyWith(color: AppColors.textSecondary)),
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
          tile(formatRsCompact(stats.receivedTodayPaisa), 'Received', AppColors.textPrimary),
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
