import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_providers.dart';
import '../../bridge/paidcheck_channel.dart';
import '../../core/time.dart';
import 'create_pin_screen.dart';
import 'onboarding_screens.dart';

enum _Step {
  splash,
  welcome,
  how,
  who,
  disclosure,
  access,
  wallets,
  battery,
  business,
  pin,
  done,
}

/// First-run flow (§10.2 item 1): linear, one time, back goes one step.
///
/// Notification-access settings only open after the disclosure tap, and
/// consent is recorded on that tap — leaving the screen is not consent.
class OnboardingFlow extends ConsumerStatefulWidget {
  /// Skip the splash (when re-entering after "Delete all data").
  final bool showSplash;

  const OnboardingFlow({super.key, this.showSplash = true});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow>
    with WidgetsBindingObserver {
  late _Step _step = widget.showSplash ? _Step.splash : _Step.welcome;
  bool _forward = true;

  Set<String>? _selectedApps;
  List<bool> _battery = [false, false, false];
  List<bool> _business = [false, false, false];
  String _manufacturer = '';
  Timer? _splashTimer;
  int _finishedAt = const SystemClock().nowMillis();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_step == _Step.splash) {
      _splashTimer = Timer(const Duration(milliseconds: 1400), () {
        if (mounted && _step == _Step.splash) _go(_Step.welcome);
      });
    }
    PaidCheckBridge.getManufacturer().then((m) {
      if (mounted) setState(() => _manufacturer = m);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system settings page: re-check access (§10.2).
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(listenerHealthProvider);
      ref.invalidate(walletAppsProvider);
    }
  }

  void _go(_Step to) {
    setState(() {
      _forward = to.index > _step.index;
      _step = to;
    });
  }

  void _back() {
    if (_step.index > _Step.welcome.index) _go(_Step.values[_step.index - 1]);
  }

  Future<void> _agree() async {
    await ref
        .read(databaseProvider)
        .setSetting('consent_given_at', '${const SystemClock().nowMillis()}');
    await PaidCheckBridge.setConsent(true);
    if (mounted) _go(_Step.access);
  }

  Future<void> _finish() async {
    final apps = ref.read(walletAppsProvider).asData?.value ?? const [];
    final chosen = (_selectedApps ?? apps.where((a) => a.installed).map((a) => a.package).toSet())
        .toList();
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.setEnabledPackages(chosen);
    await notifier.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(walletAppsProvider).asData?.value ?? const [];
    final health = ref.watch(listenerHealthProvider).asData?.value ?? ListenerHealth.off;
    final selected =
        _selectedApps ?? apps.where((a) => a.installed).map((a) => a.package).toSet();

    final page = switch (_step) {
      _Step.splash => const SplashScreen(),
      _Step.welcome => WelcomeScreen(onNext: () => _go(_Step.how)),
      _Step.how => HowItWorksScreen(onBack: _back, onNext: () => _go(_Step.who)),
      _Step.who => WhoBuiltScreen(onBack: _back, onNext: () => _go(_Step.disclosure)),
      _Step.disclosure => DisclosureScreen(onBack: _back, onAgree: _agree),
      _Step.access => NotificationAccessScreen(
          enabled: health.enabled,
          onBack: _back,
          onOpenSettings: () => PaidCheckBridge.openListenerSettings(),
          onContinue: () => _go(_Step.wallets),
        ),
      _Step.wallets => ChooseWalletAppsScreen(
          apps: apps,
          selected: selected,
          onBack: _back,
          onToggle: (pkg, on) => setState(() {
            final next = {...selected};
            on ? next.add(pkg) : next.remove(pkg);
            _selectedApps = next;
          }),
          onContinue: () => _go(_Step.battery),
        ),
      _Step.battery => BatteryScreen(
          guide: BatteryGuide.forManufacturer(_manufacturer),
          detected: _manufacturer.isNotEmpty && _manufacturer != 'unknown',
          done: _battery,
          onBack: _back,
          onToggle: (i) => setState(() {
            _battery = [..._battery]..[i] = !_battery[i];
          }),
          onOpenSettings: () => PaidCheckBridge.openBatterySettings(),
          onContinue: () => _go(_Step.business),
        ),
      _Step.business => BusinessPhoneScreen(
          checked: _business,
          onBack: _back,
          onToggle: (i) => setState(() {
            _business = [..._business]..[i] = !_business[i];
          }),
          onContinue: () => _go(_Step.pin),
        ),
      _Step.pin => CreatePinScreen(
          onBack: _back,
          onCreated: (pin) async {
            await ref.read(pinServiceProvider).setPin(pin);
            if (mounted) {
              _finishedAt = const SystemClock().nowMillis();
              _go(_Step.done);
            }
          },
        ),
      _Step.done => AllSetScreen(
          listening: health.enabled,
          walletApps: selected.length,
          batteryDone: _battery.where((d) => d).length,
          batteryTotal: _battery.length,
          startedAt: _finishedAt,
          onFinish: _finish,
        ),
    };

    return PopScope(
      canPop: _step.index <= _Step.welcome.index,
      onPopInvokedWithResult: (didPop, _) {
        // The PIN screen handles its own confirm-step back.
        if (!didPop && _step != _Step.pin && _step != _Step.done) _back();
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, anim) {
          final isIncoming = child.key == ValueKey(_step);
          final begin = Offset((_forward ? 1 : -1) * (isIncoming ? 0.06 : -0.06), 0);
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: begin, end: Offset.zero).animate(anim),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(key: ValueKey(_step), child: page),
      ),
    );
  }
}
