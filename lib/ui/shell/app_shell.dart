import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../actions/action_result.dart';
import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../check/check_flow_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import '../history/check_detail_screen.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../kit/kit.dart';
import '../paywall/license_key_screen.dart';
import '../paywall/paywall_screen.dart';
import '../payments/payments_screen.dart';
import '../settings/settings_screen.dart';
import '../view_models.dart';

/// Home / History / Payments / Settings behind the bottom nav (§10.3).
///
/// Also owns the inbox drain: on start, on resume, and on every
/// `inboxUpdated` event (§7.4).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  int _tab = 0;
  int _historyFilter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final ingestor = ref.read(inboxIngestorProvider);
    ingestor.startListening(onDrained: (_) => _refresh());
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(inboxIngestorProvider).drain();
    } catch (_) {
      // Native side not reachable (e.g. tests); the UI still renders.
    }
    ref.invalidate(listenerHealthProvider);
    // Silent daily license refresh; failures change nothing (PRD 13.6).
    ref.read(planActionsProvider).refreshSilently();
  }

  void _openPaywall() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PaywallScreen(
        onEnterKey: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LicenseKeyScreen()),
        ),
      ),
    ));
  }

  void _openCheck(CheckView check) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CheckDetailScreen(
        check: check,
        onUnlink: check.status == CheckStatus.claimed ? () => _unlink(check) : null,
      ),
    ));
  }

  void _pickFromGallery() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => CheckFlowScreen(
        source: (s) => s.pickFromGallery(),
        nextSource: (s) => s.pickFromGallery(),
        onFinish: () => Navigator.of(ctx).pop(),
      ),
    ));
  }

  /// Owner PIN, then the claimed check is released and its payment unlinked.
  Future<void> _unlink(CheckView check) async {
    if (!await showOwnerPinSheet(context, message: 'Unlinking a payment is an owner action.')) return;
    final r = await ref.read(checkActionsProvider).unlink.run(check.id);
    if (!mounted) return;
    if (r is ActionDone) Navigator.of(context).pop(); // back from the detail screen
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: IndexedStack(
          index: _tab,
          children: [
            HomeScreen(
              onPickGallery: _pickFromGallery,
              onOpenCheck: _openCheck,
              onSeeAll: () => setState(() {
                _historyFilter = 1;
                _tab = 1;
              }),
              onUpgrade: _openPaywall,
            ),
            HistoryScreen(
              initialFilter: _historyFilter,
              onOpenCheck: _openCheck,
              onCheckScreenshot: () => setState(() => _tab = 0),
            ),
            PaymentsScreen(onUpgrade: _openPaywall),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: BottomNav(
          index: _tab,
          onChanged: (i) => setState(() {
            if (i != 1) _historyFilter = 0;
            _tab = i;
          }),
        ),
      ),
    );
  }
}
