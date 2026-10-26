import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';

/// Icon + colours that represent a check in lists (verdict decides, "Marked
/// used" overrides).
({IconData icon, Color color, Color tint}) checkLead(CheckView c) {
  if (c.markedUsed) {
    return (
      icon: LucideIcons.history,
      color: AppColors.predates,
      tint: AppColors.predatesTint,
    );
  }
  if (c.status == CheckStatus.fulfilled) {
    return (
      icon: LucideIcons.check,
      color: AppColors.verified,
      tint: AppColors.verifiedTint,
    );
  }
  final s = VerdictStyle.of(c.verdict);
  return (icon: s.icon, color: s.color, tint: s.tint);
}

/// History (L1 / L5): every check with its verdict and status.
class HistoryScreen extends ConsumerStatefulWidget {
  final ValueChanged<CheckView> onOpenCheck;
  final VoidCallback onCheckScreenshot;

  /// Pre-selects the "Needs action" filter (Home bell, "See all").
  final int initialFilter;

  const HistoryScreen({
    super.key,
    required this.onOpenCheck,
    required this.onCheckScreenshot,
    this.initialFilter = 0,
  });

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  static const _filters = ['All', 'Needs action', 'Confirmed', 'Rejected'];
  late int _filter = widget.initialFilter;
  bool _searching = false;
  final _query = TextEditingController();

  @override
  void didUpdateWidget(HistoryScreen old) {
    super.didUpdateWidget(old);
    if (widget.initialFilter != old.initialFilter) {
      _filter = widget.initialFilter;
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matchesFilter(CheckView c) => switch (_filter) {
        1 => c.needsAction,
        2 => c.status == CheckStatus.fulfilled,
        3 => c.status == CheckStatus.rejected,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(checksProvider);
    final all = (async.asData?.value ?? const []).map(CheckView.fromCheck).toList();

    if (async.hasValue && all.isEmpty) {
      return ScreenFrame(
        title: 'History',
        largeTitle: true,
        children: [
          const SizedBox(height: 80),
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(LucideIcons.history, size: 36, color: AppColors.textTertiary),
            ),
          ),
          const SizedBox(height: 20),
          Text('No checks yet', textAlign: TextAlign.center, style: AppText.h1),
          const SizedBox(height: 8),
          Text(
            'Every screenshot you check shows up here with its verdict, so you can look back at any order.',
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          AppButton(label: 'Check a screenshot', onPressed: widget.onCheckScreenshot),
        ],
      );
    }

    final q = _query.text.trim().toLowerCase();
    final shown = all
        .where(_matchesFilter)
        .where((c) => q.isEmpty || (c.name ?? '').toLowerCase().contains(q))
        .toList();

    // Group by day, keeping newest first.
    final groups = <String, List<CheckView>>{};
    for (final c in shown) {
      groups.putIfAbsent(dayLabel(c.createdAt), () => []).add(c);
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBarRow(
              title: 'History',
              large: true,
              trailing: IconButton(
                tooltip: _searching ? 'Close search' : 'Search',
                onPressed: () => setState(() {
                  _searching = !_searching;
                  if (!_searching) _query.clear();
                }),
                icon: Icon(
                  _searching ? LucideIcons.x : LucideIcons.search,
                  size: 22,
                ),
              ),
            ),
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 8),
                child: TextField(
                  controller: _query,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  style: AppText.bodyMedium,
                  decoration: InputDecoration(
                    hintText: 'Search by name',
                    hintStyle: AppText.body.copyWith(color: AppColors.textTertiary),
                    filled: true,
                    fillColor: AppColors.surface,
                    prefixIcon: const Icon(LucideIcons.search, size: 18),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
            FilterChips(
              labels: _filters,
              selected: _filter,
              onChanged: (i) => setState(() => _filter = i),
            ),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Text(
                        'No checks match.',
                        style: AppText.body.copyWith(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen, 4, AppSpacing.screen, 16),
                      children: [
                        for (final e in groups.entries) ...[
                          GroupLabel(e.key),
                          ListGroup(
                            children: [
                              for (final c in e.value)
                                _CheckRow(check: c, onTap: () => widget.onOpenCheck(c)),
                            ],
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final CheckView check;
  final VoidCallback onTap;

  const _CheckRow({required this.check, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final lead = checkLead(check);
    final amount = check.amountPaisa == null ? '' : formatRs(check.amountPaisa!);
    final sub = [
      if (amount.isNotEmpty) amount,
      formatClock(check.createdAt),
    ].join(' · ');

    return ListRow(
      onTap: onTap,
      lead: RowLead.icon(lead.icon, color: lead.color, tint: lead.tint),
      title: displayName(check.name),
      subtitle: sub,
      trailing: check.markedUsed
          ? const StatusChip(
              label: 'Marked used',
              color: AppColors.predates,
              tint: AppColors.predatesTint,
            )
          : StatusChip.check(check.status),
    );
  }
}
