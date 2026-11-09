/// Debug-only index of every Figma frame ("PaidCheck — App UI v1"), each
/// rendered with sample data in an isolated provider scope. Nothing here
/// touches the real database, PIN or listener. Demo PIN: 1234.
library;

import 'package:flutter/material.dart';

import '../check/review_screen.dart';
import '../history/check_detail_screen.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../kit/kit.dart';
import '../onboarding/create_pin_screen.dart';
import '../onboarding/onboarding_screens.dart';
import '../paywall/paywall_screen.dart';
import '../paywall/subscription_screen.dart';
import '../payments/payments_screen.dart';
import '../settings/matching_rules_screen.dart';
import '../settings/privacy_data_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/wallet_apps_screen.dart';
import '../view_models.dart';
import 'gallery_scope.dart';
import 'kit_gallery_screen.dart';
import 'gallery_demos.dart';
import 'sample_data.dart';

class _Entry {
  final String label;
  final GalleryConfig cfg;
  final Widget Function(BuildContext) build;

  const _Entry(this.label, this.build, {this.cfg = const GalleryConfig()});
}

class DesignGallery extends StatelessWidget {
  const DesignGallery({super.key});

  void _open(BuildContext context, _Entry e) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GalleryScope(
          config: e.cfg,
          child: Builder(builder: e.build),
        ),
      ),
    );
  }

  List<(String, List<_Entry>)> _sections() => [
    (
      'Verdicts',
      [
        _Entry('V1 · Payment received', (_) => galleryVerdict(Sample.v1())),
        _Entry('V2 · Bank transfer matched', (_) => galleryVerdict(Sample.v2())),
        _Entry('V2b · Transfer matched — large amount', (_) => galleryVerdict(Sample.v2b())),
        _Entry('V3 · Two payments look the same', (_) => galleryVerdict(Sample.v3())),
        _Entry('V4 · Screenshot already used', (_) => galleryVerdict(Sample.v4())),
        _Entry('V5 · Two orders, one payment', (_) => galleryVerdict(Sample.v5())),
        _Entry('V6 · Sent before setup', (_) => galleryVerdict(Sample.v6())),
        _Entry('V7 · No payment found', (_) => galleryVerdict(Sample.v7())),
        _Entry('V7b · Amount mismatch', (_) => galleryVerdict(Sample.v7b())),
        _Entry('V7c · Sender not shown', (_) => galleryVerdict(Sample.v7c())),
        _Entry('Order confirmed', (_) => galleryOrderConfirmed()),
        _Entry('Owner PIN · bottom sheet', (_) => galleryPinSheetDemo()),
      ],
    ),
    (
      'Home & check',
      [
        _Entry(
          'H1 · Home',
          (c) => HomeScreen(
            onPickGallery: () {},
            onOpenCheck: (_) {},
            onSeeAll: () {},
            onUpgrade: () {},
          ),
        ),
        _Entry(
          'H2 · Home — not listening',
          (c) => HomeScreen(
            onPickGallery: () {},
            onOpenCheck: (_) {},
            onSeeAll: () {},
            onUpgrade: () {},
          ),
          cfg: const GalleryConfig(listening: false),
        ),
        _Entry('H4 · Reading screenshot', (c) => const ReadingDemo()),
        _Entry(
          'H5 · Review details',
          (c) => ReviewScreen(
            initialAmountPaisa: 250000,
            initialTid: '8T4K2M9QXL',
            initialName: 'Ayesha Khan',
            readTime: 'Read on this phone in 1.2 s',
            network: 'JazzCash',
            onBack: () => Navigator.of(c).pop(),
            onSubmit: (_) => Navigator.of(c).pop(),
          ),
        ),
        _Entry(
          "H6 · Review — couldn't read ID",
          (c) => ReviewScreen(
            initialAmountPaisa: 320000,
            initialName: 'Bilal Ahmed',
            readTime: 'Read on this phone in 1.2 s',
            network: 'Bank app',
            tidUnclear: true,
            onBack: () => Navigator.of(c).pop(),
            onSubmit: (_) => Navigator.of(c).pop(),
          ),
        ),
      ],
    ),
    (
      'History & payments',
      [
        _Entry(
          'L1 · History',
          (c) => HistoryScreen(
            onOpenCheck: (v) =>
                Navigator.of(c)
                    .push(MaterialPageRoute<void>(builder: (_) => CheckDetailScreen(check: v))),
            onCheckScreenshot: () {},
          ),
        ),
        _Entry(
          'L2 · Check detail',
          (c) => CheckDetailScreen(check: CheckView.fromCheck(Sample.checks().first)),
        ),
        _Entry(
          'L3 · Payments (Pro)',
          (c) => PaymentsScreen(onUpgrade: () {}),
          cfg: const GalleryConfig(pro: true),
        ),
        _Entry('L3 · Payments (Free — locked)', (c) => PaymentsScreen(onUpgrade: () {})),
        _Entry('L4 · Resolve conflict', (_) => galleryResolve()),
        _Entry(
          'L5 · History — empty',
          (c) => HistoryScreen(onOpenCheck: (_) {}, onCheckScreenshot: () {}),
          cfg: const GalleryConfig(emptyChecks: true),
        ),
      ],
    ),
    (
      'Settings & Pro',
      [
        _Entry(
          'S1 · Settings (Pro)',
          (c) => const SettingsScreen(),
          cfg: const GalleryConfig(pro: true),
        ),
        _Entry('S1 · Settings (Free)', (c) => const SettingsScreen()),
        _Entry('S2 · Matching rules', (_) => const MatchingRulesScreen()),
        _Entry('S3 · Wallet apps', (_) => const WalletAppsScreen()),
        _Entry('S4 · Paywall', (c) => PaywallScreen(limitReached: true, onEnterKey: () {})),
        _Entry(
          'S5 · License',
          (c) => const SubscriptionScreen(checks: 312, problemsCaught: 9, reusedStopped: 4),
          cfg: const GalleryConfig(pro: true),
        ),
        _Entry('S6 · Privacy & data', (_) => const PrivacyDataScreen()),
      ],
    ),
    (
      'Onboarding',
      [
        _Entry('O1 · Splash', (_) => const SplashScreen()),
        _Entry('O2 · Welcome', (c) => WelcomeScreen(onNext: () => Navigator.of(c).pop())),
        _Entry(
          'O3 · How it works',
          (c) => HowItWorksScreen(onBack: () => Navigator.of(c).pop(), onNext: () {}),
        ),
        _Entry(
          'O4 · Who built this',
          (c) => WhoBuiltScreen(onBack: () => Navigator.of(c).pop(), onNext: () {}),
        ),
        _Entry(
          'O5 · Privacy disclosure',
          (c) => DisclosureScreen(onBack: () => Navigator.of(c).pop(), onAgree: () {}),
        ),
        _Entry(
          'O6 · Notification access',
          (c) => NotificationAccessScreen(
            enabled: false,
            onBack: () => Navigator.of(c).pop(),
            onOpenSettings: () {},
            onContinue: () {},
          ),
        ),
        _Entry('O7 · Choose wallet apps', (c) => const WalletsDemo()),
        _Entry('O8 · Keep PaidCheck running', (c) => const BatteryDemo()),
        _Entry(
          'O9 · Business phone setup',
          (c) => BusinessPhoneScreen(
            checked: const [true, true, false],
            onBack: () => Navigator.of(c).pop(),
            onToggle: (_) {},
            onContinue: () {},
          ),
        ),
        _Entry(
          'O10 · Create owner PIN',
          (c) => CreatePinScreen(
            onBack: () => Navigator.of(c).pop(),
            onCreated: (_) async => Navigator.of(c).pop(),
          ),
        ),
        _Entry(
          "O11 · You're all set",
          (c) => AllSetScreen(
            listening: true,
            walletApps: 5,
            batteryDone: 2,
            batteryTotal: 3,
            startedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
            onFinish: () => Navigator.of(c).pop(),
          ),
        ),
      ],
    ),
    ('Components', [_Entry('Kit gallery', (_) => const KitGalleryScreen())]),
  ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      title: 'Design gallery',
      onBack: () => Navigator.of(context).maybePop(),
      children: [
        const NoteBanner('Debug only. Every Figma frame with sample data. Owner PIN here is 1234.'),
        for (final (title, entries) in _sections()) ...[
          GroupLabel(title),
          ListGroup(
            children: [
              for (final e in entries) ListRow(title: e.label, onTap: () => _open(context, e)),
            ],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
