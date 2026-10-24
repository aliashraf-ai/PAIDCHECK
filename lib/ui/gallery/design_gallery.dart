/// Debug-only index of every Figma frame ("PaidCheck — App UI v1"), each
/// rendered with sample data in an isolated provider scope. Nothing here
/// touches the real database, PIN or listener. Demo PIN: 1234.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_providers.dart';
import '../../core/allowlist.dart';
import '../../core/db/database.dart';
import '../../core/pin_service.dart';
import '../check/reading_screen.dart';
import '../check/review_screen.dart';
import '../history/check_detail_screen.dart';
import '../history/history_screen.dart';
import '../history/resolve_conflict_screen.dart';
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
import '../verdict/order_confirmed_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import '../verdict/verdict_screen.dart';
import '../view_models.dart';
import 'kit_gallery_screen.dart';
import 'sample_data.dart';

class _GalleryPin extends PinService {
  @override
  Future<bool> get isSet async => true;
  @override
  Future<int> get length async => 4;
  @override
  Duration? get lockedFor => null;
  @override
  Future<PinResult> verify(String pin) async =>
      pin == '1234' ? PinResult.ok : PinResult.wrong;
  @override
  Future<void> setPin(String pin) async {}
  @override
  Future<void> clear() async {}
}

class _Cfg {
  final bool pro;
  final bool listening;
  final bool emptyChecks;
  const _Cfg({this.pro = false, this.listening = true, this.emptyChecks = false});
}

/// Wraps a screen in sample-data providers.
class _SampleScope extends StatefulWidget {
  final _Cfg cfg;
  final Widget child;

  const _SampleScope({required this.cfg, required this.child});

  @override
  State<_SampleScope> createState() => _SampleScopeState();
}

class _SampleScopeState extends State<_SampleScope> {
  late final PaidCheckDatabase _db = PaidCheckDatabase.forTesting(NativeDatabase.memory());

  @override
  void initState() {
    super.initState();
    _db.setSetting('shop_name', 'Sweet Crumbs');
    _db.setSetting(
      'ledger_start_at',
      '${DateTime(2026, 10, 18, 10, 2).toUtc().millisecondsSinceEpoch}',
    );
  }

  @override
  void dispose() {
    _db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.cfg;
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(_db),
        pinServiceProvider.overrideWithValue(_GalleryPin()),
        checksProvider.overrideWith(
          (ref) => Stream.value(cfg.emptyChecks ? const [] : Sample.checks()),
        ),
        paymentsProvider.overrideWith((ref) => Stream.value(Sample.payments())),
        planProvider.overrideWith(
          (ref) async => PlanInfo(isPro: cfg.pro, freeChecksLeft: 3),
        ),
        listenerHealthProvider.overrideWith(
          (ref) async => ListenerHealth(
            enabled: cfg.listening,
            lastPaymentSeenAt: DateTime.now()
                .subtract(Duration(minutes: cfg.listening ? 3 : 120))
                .toUtc()
                .millisecondsSinceEpoch,
          ),
        ),
        batteryOptimisedProvider.overrideWith((ref) async => true),
        walletAppsProvider.overrideWith(
          (ref) async => const [
            WalletApp(package: 'a', network: 'jazzcash', name: 'JazzCash', initials: 'JC', installed: true),
            WalletApp(package: 'b', network: 'easypaisa', name: 'Easypaisa', initials: 'EP', installed: true),
            WalletApp(package: 'c', network: 'sadapay', name: 'SadaPay', initials: 'SP', installed: true),
            WalletApp(package: 'd', network: 'nayapay', name: 'NayaPay', initials: 'NP', installed: true),
            WalletApp(package: 'e', network: 'bank_meezan', name: 'Meezan Bank', initials: 'MB', installed: true),
            WalletApp(package: 'f', network: 'bank_hbl', name: 'HBL Mobile', initials: 'HB', installed: false),
          ],
        ),
      ],
      child: widget.child,
    );
  }
}

class _Entry {
  final String label;
  final _Cfg cfg;
  final Widget Function(BuildContext) build;

  const _Entry(this.label, this.build, {this.cfg = const _Cfg()});
}

class DesignGallery extends StatelessWidget {
  const DesignGallery({super.key});

  void _open(BuildContext context, _Entry e) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _SampleScope(
        cfg: e.cfg,
        child: Builder(builder: e.build),
      ),
    ));
  }

  // Verdict screen that behaves like the real flow enough to review it.
  static Widget _verdict(VerdictScreenData d) => Builder(
        builder: (context) => VerdictScreen(
          data: d,
          onAction: (a) async {
            final nav = Navigator.of(context);
            switch (a) {
              case VerdictAction.confirmOrder:
                nav.pushReplacement(MaterialPageRoute<void>(
                  builder: (_) => _orderConfirmed(),
                ));
              case VerdictAction.ownerPickPayment ||
                    VerdictAction.ownerConfirmInBank ||
                    VerdictAction.markUsed:
                await showOwnerPinSheet(context, message: 'Demo PIN is 1234.');
              case VerdictAction.ownerChooseOrder:
                if (await showOwnerPinSheet(context, message: 'Demo PIN is 1234.') &&
                    context.mounted) {
                  nav.push(MaterialPageRoute<void>(builder: (_) => _resolve()));
                }
              default:
                nav.pop();
            }
          },
        ),
      );

  static Widget _orderConfirmed() => Builder(
        builder: (context) => OrderConfirmedScreen(
          amountPaisa: 250000,
          payerName: 'Ayesha Khan',
          orderNote: 'Chocolate fudge cake',
          confirmedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          transactionId: '8T4K2M9QXL',
          onNext: () => Navigator.of(context).pop(),
          onHome: () => Navigator.of(context).pop(),
        ),
      );

  static Widget _resolve() => Builder(
        builder: (context) => ResolveConflictScreen(
          amountPaisa: 400000,
          from: 'Zara Ali',
          via: 'Raast · UBL · 2:05 PM',
          orderA: const OrderView(
            label: 'Order A',
            detail: 'Claimed 2:10 PM · Birthday cake #A-118',
          ),
          orderB: const OrderView(
            label: 'Order B',
            detail: 'Scanned 4:20 PM · Cupcakes ×12',
          ),
          onResolve: (_) => Navigator.of(context).pop(),
        ),
      );

  static Widget _pinSheetDemo() => Builder(
        builder: (context) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            showOwnerPinSheet(
              context,
              message: 'Choosing a payment is an owner action. Hand the phone to the owner.',
            );
          });
          return const ColoredBox(color: AppColors.ink900, child: SizedBox.expand());
        },
      );

  List<(String, List<_Entry>)> _sections() => [
        ('Verdicts', [
          _Entry('V1 · Payment received', (_) => _verdict(Sample.v1())),
          _Entry('V2 · Bank transfer matched', (_) => _verdict(Sample.v2())),
          _Entry('V2b · Transfer matched — large amount', (_) => _verdict(Sample.v2b())),
          _Entry('V3 · Two payments look the same', (_) => _verdict(Sample.v3())),
          _Entry('V4 · Screenshot already used', (_) => _verdict(Sample.v4())),
          _Entry('V5 · Two orders, one payment', (_) => _verdict(Sample.v5())),
          _Entry('V6 · Sent before setup', (_) => _verdict(Sample.v6())),
          _Entry('V7 · No payment found', (_) => _verdict(Sample.v7())),
          _Entry('V7b · Amount mismatch', (_) => _verdict(Sample.v7b())),
          _Entry('Order confirmed', (_) => _orderConfirmed()),
          _Entry('Owner PIN · bottom sheet', (_) => _pinSheetDemo()),
        ]),
        ('Home & check', [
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
            cfg: const _Cfg(listening: false),
          ),
          _Entry('H4 · Reading screenshot', (c) => const _ReadingDemo()),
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
        ]),
        ('History & payments', [
          _Entry(
            'L1 · History',
            (c) => HistoryScreen(
              onOpenCheck: (v) => Navigator.of(c).push(MaterialPageRoute<void>(
                builder: (_) => CheckDetailScreen(check: v),
              )),
              onCheckScreenshot: () {},
            ),
          ),
          _Entry(
            'L2 · Check detail',
            (c) => CheckDetailScreen(
              check: CheckView.fromRow(Sample.checks().first),
            ),
          ),
          _Entry('L3 · Payments (Pro)', (c) => PaymentsScreen(onUpgrade: () {}), cfg: const _Cfg(pro: true)),
          _Entry('L3 · Payments (Free — locked)', (c) => PaymentsScreen(onUpgrade: () {})),
          _Entry('L4 · Resolve conflict', (_) => _resolve()),
          _Entry(
            'L5 · History — empty',
            (c) => HistoryScreen(onOpenCheck: (_) {}, onCheckScreenshot: () {}),
            cfg: const _Cfg(emptyChecks: true),
          ),
        ]),
        ('Settings & Pro', [
          _Entry(
            'S1 · Settings (Pro)',
            (c) => SettingsScreen(onUpgrade: () {}, onRestore: () {}),
            cfg: const _Cfg(pro: true),
          ),
          _Entry(
            'S1 · Settings (Free)',
            (c) => SettingsScreen(onUpgrade: () {}, onRestore: () {}),
          ),
          _Entry('S2 · Matching rules', (_) => const MatchingRulesScreen()),
          _Entry('S3 · Wallet apps', (_) => const WalletAppsScreen()),
          _Entry(
            'S4 · Paywall',
            (c) => PaywallScreen(limitReached: true, onUpgrade: () {}, onRestore: () {}),
          ),
          _Entry(
            'S5 · Subscription',
            (c) => SubscriptionScreen(
              onUpgrade: () {},
              onRestore: () {},
              renewsText: 'Renews 20 Nov 2026 · Rs 1,000 / month',
              checks: 312,
              problemsCaught: 9,
              reusedStopped: 4,
            ),
            cfg: const _Cfg(pro: true),
          ),
          _Entry('S6 · Privacy & data', (_) => const PrivacyDataScreen()),
        ]),
        ('Onboarding', [
          _Entry('O1 · Splash', (_) => const SplashScreen()),
          _Entry('O2 · Welcome', (c) => WelcomeScreen(onNext: () => Navigator.of(c).pop())),
          _Entry('O3 · How it works',
              (c) => HowItWorksScreen(onBack: () => Navigator.of(c).pop(), onNext: () {})),
          _Entry('O4 · Who built this',
              (c) => WhoBuiltScreen(onBack: () => Navigator.of(c).pop(), onNext: () {})),
          _Entry('O5 · Privacy disclosure',
              (c) => DisclosureScreen(onBack: () => Navigator.of(c).pop(), onAgree: () {})),
          _Entry(
            'O6 · Notification access',
            (c) => NotificationAccessScreen(
              enabled: false,
              onBack: () => Navigator.of(c).pop(),
              onOpenSettings: () {},
              onContinue: () {},
            ),
          ),
          _Entry('O7 · Choose wallet apps', (c) => const _WalletsDemo()),
          _Entry('O8 · Keep PaidCheck running', (c) => const _BatteryDemo()),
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
        ]),
        ('Components', [
          _Entry('Kit gallery', (_) => const KitGalleryScreen()),
        ]),
      ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      title: 'Design gallery',
      onBack: () => Navigator.of(context).maybePop(),
      children: [
        const NoteBanner(
          'Debug only. Every Figma frame with sample data. Owner PIN here is 1234.',
        ),
        for (final (title, entries) in _sections()) ...[
          GroupLabel(title),
          ListGroup(
            children: [
              for (final e in entries)
                ListRow(title: e.label, onTap: () => _open(context, e)),
            ],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ReadingDemo extends StatefulWidget {
  const _ReadingDemo();

  @override
  State<_ReadingDemo> createState() => _ReadingDemoState();
}

class _ReadingDemoState extends State<_ReadingDemo> {
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  Future<void> _tick() async {
    while (mounted && _step < 3) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted) setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) => ReadingScreen(
        step: _step,
        amountText: _step >= 1 ? 'Rs 2,500' : null,
        onBack: () => Navigator.of(context).pop(),
      );
}

class _WalletsDemo extends ConsumerStatefulWidget {
  const _WalletsDemo();

  @override
  ConsumerState<_WalletsDemo> createState() => _WalletsDemoState();
}

class _WalletsDemoState extends ConsumerState<_WalletsDemo> {
  final Set<String> _sel = {'a', 'b', 'c', 'd', 'e'};

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(walletAppsProvider).asData?.value ?? const [];
    return ChooseWalletAppsScreen(
      apps: apps,
      selected: _sel,
      onBack: () => Navigator.of(context).pop(),
      onToggle: (p, on) => setState(() => on ? _sel.add(p) : _sel.remove(p)),
      onContinue: () {},
    );
  }
}

class _BatteryDemo extends StatefulWidget {
  const _BatteryDemo();

  @override
  State<_BatteryDemo> createState() => _BatteryDemoState();
}

class _BatteryDemoState extends State<_BatteryDemo> {
  List<bool> _done = [true, true, false];

  @override
  Widget build(BuildContext context) => BatteryScreen(
        guide: BatteryGuide.forManufacturer('Xiaomi'),
        detected: true,
        done: _done,
        onBack: () => Navigator.of(context).pop(),
        onToggle: (i) => setState(() => _done = [..._done]..[i] = !_done[i]),
        onOpenSettings: () {},
        onContinue: () {},
      );
}
