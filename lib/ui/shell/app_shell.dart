import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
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
      builder: (_) => CheckDetailScreen(check: check),
    ));
  }

  void _pickFromGallery() {
    // TODO(M4): gallery intake -> OCR -> extractor -> matcher.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Screenshot checking arrives with the check flow.')),
    );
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
