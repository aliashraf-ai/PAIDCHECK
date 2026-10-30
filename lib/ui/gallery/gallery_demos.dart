/// Small stateful and helper widgets the debug design gallery needs: a verdict that
/// behaves like the real flow, and the animated demos (reading, wallets, battery).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../check/reading_screen.dart';
import '../history/resolve_conflict_screen.dart';
import '../kit/kit.dart';
import '../onboarding/onboarding_screens.dart';
import '../verdict/order_confirmed_screen.dart';
import '../verdict/owner_pin_sheet.dart';
import '../verdict/verdict_screen.dart';
import '../view_models.dart';

// Verdict screen that behaves like the real flow enough to review it.
Widget galleryVerdict(VerdictScreenData d) => Builder(
  builder: (context) => VerdictScreen(
    data: d,
    onAction: (a) async {
      final nav = Navigator.of(context);
      switch (a) {
        case VerdictAction.confirmOrder:
          nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => galleryOrderConfirmed()));
        case VerdictAction.ownerPickPayment ||
            VerdictAction.ownerConfirmInBank ||
            VerdictAction.markUsed:
          await showOwnerPinSheet(context, message: 'Demo PIN is 1234.');
        case VerdictAction.ownerChooseOrder:
          if (await showOwnerPinSheet(context, message: 'Demo PIN is 1234.') && context.mounted) {
            nav.push(MaterialPageRoute<void>(builder: (_) => galleryResolve()));
          }
        default:
          nav.pop();
      }
    },
  ),
);

Widget galleryOrderConfirmed() => Builder(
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

Widget galleryResolve() => Builder(
  builder: (context) => ResolveConflictScreen(
    amountPaisa: 400000,
    from: 'Zara Ali',
    via: 'Raast · UBL · 2:05 PM',
    orderA: const OrderView(label: 'Order A', detail: 'Claimed 2:10 PM · Birthday cake #A-118'),
    orderB: const OrderView(label: 'Order B', detail: 'Scanned 4:20 PM · Cupcakes ×12'),
    onResolve: (_) => Navigator.of(context).pop(),
  ),
);

Widget galleryPinSheetDemo() => Builder(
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

class ReadingDemo extends StatefulWidget {
  const ReadingDemo({super.key});

  @override
  State<ReadingDemo> createState() => _ReadingDemoState();
}

class _ReadingDemoState extends State<ReadingDemo> {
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

class WalletsDemo extends ConsumerStatefulWidget {
  const WalletsDemo({super.key});

  @override
  ConsumerState<WalletsDemo> createState() => _WalletsDemoState();
}

class _WalletsDemoState extends ConsumerState<WalletsDemo> {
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

class BatteryDemo extends StatefulWidget {
  const BatteryDemo({super.key});

  @override
  State<BatteryDemo> createState() => _BatteryDemoState();
}

class _BatteryDemoState extends State<BatteryDemo> {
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
