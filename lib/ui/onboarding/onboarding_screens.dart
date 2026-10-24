import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/allowlist.dart';
import '../../core/app_links.dart';
import '../kit/kit.dart';

/// Step dots under the first four onboarding pages.
class PageDots extends StatelessWidget {
  final int count;
  final int index;

  const PageDots({super.key, required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 22 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == index ? AppColors.ink900 : AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}

/// App mark used on splash, home and settings.
class LogoTile extends StatelessWidget {
  final double size;
  final Color background;
  final Color foreground;

  const LogoTile({
    super.key,
    this.size = 72,
    this.background = AppColors.surface,
    this.foreground = AppColors.ink900,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(LucideIcons.receiptText, size: size * 0.48, color: foreground),
    );
  }
}

// ───────── O1 · Splash ─────────

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      background: AppColors.ink900,
      light: false,
      crossAxis: CrossAxisAlignment.center,
      note: 'Works offline · Your data stays on this phone',
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height * 0.30),
        const LogoTile(),
        const SizedBox(height: 20),
        Text('PaidCheck', style: AppText.display.copyWith(color: Colors.white)),
        const SizedBox(height: 8),
        Text(
          'Payment screenshots, checked in 2 seconds',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: Colors.white.withValues(alpha: 0.65)),
        ),
      ],
    );
  }
}

// ───────── O2 · Welcome ─────────

class WelcomeScreen extends StatelessWidget {
  final VoidCallback onNext;

  const WelcomeScreen({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    Widget mini(IconData icon, String top, String bottom) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.subtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(top, style: AppText.caption.copyWith(color: AppColors.textTertiary)),
                    Text(bottom, style: AppText.smallMedium),
                  ],
                ),
              ),
            ],
          ),
        );

    return ScreenFrame(
      background: AppColors.surface,
      actions: [
        const PageDots(count: 4, index: 0),
        AppButton(label: 'Get started', onPressed: onNext),
      ],
      children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              mini(LucideIcons.wallet, 'Wallet app · now', 'You received Rs 2,500 from Ayesha Khan'),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.scan, size: 14, color: AppColors.textTertiary),
                    const SizedBox(width: 6),
                    Text(
                      'matched against',
                      style: AppText.caption.copyWith(color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
              mini(LucideIcons.image, "Buyer's screenshot", 'Rs 2,500 · TID 8T4K2M9QXL'),
              const SizedBox(height: 12),
              const StatusChip(
                label: 'Payment received',
                color: Colors.white,
                tint: AppColors.verified,
                icon: LucideIcons.check,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text('Stop fake payment screenshots', style: AppText.display),
        const SizedBox(height: 10),
        Text(
          "PaidCheck matches a buyer's screenshot against payments that actually arrived on this phone.",
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

// ───────── O3 · How it works ─────────

class HowItWorksScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;

  const HowItWorksScreen({super.key, required this.onBack, required this.onNext});

  static const _steps = [
    (
      'Payments arrive',
      'PaidCheck quietly records incoming JazzCash, Easypaisa and bank alerts on this phone.',
    ),
    (
      'Share the screenshot',
      "From WhatsApp, share the buyer's payment screenshot to PaidCheck.",
    ),
    (
      'Get a clear verdict',
      'Green means the money is in. Every other colour tells you exactly what to do next.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      background: AppColors.surface,
      onBack: onBack,
      actions: [
        const PageDots(count: 4, index: 1),
        AppButton(label: 'Continue', onPressed: onNext),
      ],
      children: [
        Text('How PaidCheck works', style: AppText.display),
        const SizedBox(height: 22),
        for (var i = 0; i < _steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppColors.ink900, shape: BoxShape.circle),
                  child: Text(
                    '${i + 1}',
                    style: AppText.smallMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_steps[i].$1, style: AppText.title),
                      const SizedBox(height: 2),
                      Text(
                        _steps[i].$2,
                        style: AppText.body.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const NoteBanner(
          'Your balance is never read, and nothing is uploaded.',
          icon: LucideIcons.eyeOff,
        ),
      ],
    );
  }
}

// ───────── O4 · Who built this ─────────

class WhoBuiltScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;

  const WhoBuiltScreen({super.key, required this.onBack, required this.onNext});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await openLink(url);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("This link isn't published yet.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      background: AppColors.surface,
      onBack: onBack,
      actions: [
        const PageDots(count: 4, index: 2),
        AppButton(label: 'Continue', onPressed: onNext),
      ],
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.subtle, shape: BoxShape.circle),
          child: Text('AK', style: AppText.h1),
        ),
        const SizedBox(height: 16),
        Text('Built by Ali Ashraf Khokhar', style: AppText.display),
        const SizedBox(height: 10),
        Text(
          'A software engineering student building PaidCheck for Pakistani home sellers. You can see exactly how it works.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        ListGroup(
          children: [
            _linkRow(context, LucideIcons.circlePlay, 'Watch the 1-minute demo',
                'A fake screenshot, caught live', AppLinks.demoVideo),
            _linkRow(context, LucideIcons.code, 'The notification filter is open',
                'Check what PaidCheck reads', AppLinks.sourceCode),
            _linkRow(context, LucideIcons.user, 'Ali on LinkedIn',
                'Real name, real person', AppLinks.linkedIn),
          ],
        ),
      ],
    );
  }

  Widget _linkRow(BuildContext context, IconData icon, String title, String sub, String url) {
    return ListRow(
      lead: RowLead.icon(icon, color: AppColors.ink900),
      title: title,
      subtitle: sub,
      trailing: const Icon(LucideIcons.chevronRight, size: 18, color: AppColors.textTertiary),
      onTap: () => _open(context, url),
    );
  }
}

// ───────── O5 · Disclosure ─────────

class DisclosureScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onAgree;

  const DisclosureScreen({super.key, required this.onBack, required this.onAgree});

  @override
  Widget build(BuildContext context) {
    Widget block(String title, IconData icon, Color color, List<String> lines) => AppCard(
          shadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 10),
                  Text(title, style: AppText.title),
                ],
              ),
              const SizedBox(height: 8),
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(icon, size: 14, color: AppColors.textTertiary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(l, style: AppText.small.copyWith(color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );

    return ScreenFrame(
      background: AppColors.surface,
      onBack: onBack,
      actions: [
        AppButton(label: 'I understand & agree', onPressed: onAgree),
        AppButton(
          label: 'Read the privacy policy',
          kind: AppButtonKind.ghost,
          onPressed: () async {
            final ok = await openLink(AppLinks.privacyPolicy);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("The privacy policy link isn't published yet.")),
              );
            }
          },
        ),
      ],
      children: [
        Text('What PaidCheck reads', style: AppText.display),
        const SizedBox(height: 16),
        block('Reads', LucideIcons.check, AppColors.verified, const [
          'Incoming payment alerts from apps you choose',
          'Only amount, transaction ID, sender name and time',
        ]),
        const SizedBox(height: 12),
        block('Never', LucideIcons.x, AppColors.none, const [
          'Your balance or the full notification text',
          'SMS messages or OTP codes',
          'Uploads anything — it all stays on this phone',
        ]),
      ],
    );
  }
}

// ───────── O6 · Notification access ─────────

class NotificationAccessScreen extends StatelessWidget {
  final bool enabled;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;
  final VoidCallback onContinue;

  const NotificationAccessScreen({
    super.key,
    required this.enabled,
    required this.onBack,
    required this.onOpenSettings,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    const steps = ['Tap Open settings', 'Find PaidCheck in the list', 'Turn it on, then come back'];

    return ScreenFrame(
      background: AppColors.surface,
      onBack: onBack,
      actions: [
        if (enabled)
          AppButton(label: 'Continue', onPressed: onContinue)
        else ...[
          AppButton(label: 'Open settings', onPressed: onOpenSettings),
          AppButton(label: 'I turned it on', kind: AppButtonKind.ghost, onPressed: onContinue),
        ],
      ],
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Notification read, reply & control',
                style: AppText.caption.copyWith(color: AppColors.textTertiary),
              ),
              const SizedBox(height: 8),
              _AppSwitchRow(name: 'PaidCheck', on: enabled, strong: true),
              const SizedBox(height: 6),
              const Opacity(opacity: 0.5, child: _AppSwitchRow(name: 'Other app', on: false)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Allow notification access', style: AppText.display),
        const SizedBox(height: 10),
        Text(
          'This is how PaidCheck sees payments arrive. Android shows a warning — that is normal for this permission.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (enabled)
          const NoteBanner(
            'Access is on. PaidCheck can now see payments arrive.',
            icon: LucideIcons.circleCheck,
            tone: NoteTone.success,
          )
        else
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(LucideIcons.chevronRight, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 12),
                  Text(s, style: AppText.small),
                ],
              ),
            ),
      ],
    );
  }
}

class _AppSwitchRow extends StatelessWidget {
  final String name;
  final bool on;
  final bool strong;

  const _AppSwitchRow({required this.name, required this.on, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          strong
              ? const LogoTile(size: 32, background: AppColors.ink900, foreground: Colors.white)
              : Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.subtle,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: AppText.bodyMedium)),
          IgnorePointer(child: AppToggle(value: on, onChanged: (_) {})),
        ],
      ),
    );
  }
}

// ───────── O7 · Choose wallet apps ─────────

class ChooseWalletAppsScreen extends StatelessWidget {
  final List<WalletApp> apps;
  final Set<String> selected;
  final VoidCallback onBack;
  final void Function(String package, bool on) onToggle;
  final VoidCallback onContinue;

  const ChooseWalletAppsScreen({
    super.key,
    required this.apps,
    required this.selected,
    required this.onBack,
    required this.onToggle,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final installed = apps.where((a) => a.installed).toList();
    final missing = apps.where((a) => !a.installed).toList();
    final n = installed.where((a) => selected.contains(a.package)).length;

    return ScreenFrame(
      onBack: onBack,
      actions: [
        AppButton(
          label: n == 0 ? 'Continue' : 'Continue · $n ${n == 1 ? 'app' : 'apps'}',
          onPressed: onContinue,
        ),
      ],
      children: [
        Text('Which apps receive payments?', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          'PaidCheck only listens to the apps you tick.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (installed.isEmpty)
          const NoteBanner(
            'No supported wallet or bank apps found on this phone yet. You can add them later in Settings.',
          )
        else
          ListGroup(
            children: [
              for (final a in installed)
                ListRow(
                  lead: RowLead.initials(a.initials),
                  title: a.name,
                  subtitle: 'Installed',
                  trailing: AppCheckbox(
                    value: selected.contains(a.package),
                    onChanged: (v) => onToggle(a.package, v),
                  ),
                  onTap: () => onToggle(a.package, !selected.contains(a.package)),
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                ),
            ],
          ),
        if (missing.isNotEmpty) ...[
          const GroupLabel('Not installed'),
          ListGroup(
            children: [
              for (final a in missing)
                ListRow(
                  lead: RowLead.initials(a.initials),
                  title: a.name,
                  subtitle: 'Install it to listen for ${a.name.split(' ').first} alerts',
                  dim: true,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// ───────── O8 · Keep PaidCheck running ─────────

/// OEM-specific wording for the three battery changes (PRD 10.2).
class BatteryGuide {
  final String brand;
  final String reason;
  final List<(String, String)> steps;

  const BatteryGuide(this.brand, this.reason, this.steps);

  static BatteryGuide forManufacturer(String manufacturer) {
    final m = manufacturer.toLowerCase();
    if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
      return const BatteryGuide('Xiaomi', 'Xiaomi closes background apps to save battery.', [
        ('Allow autostart', 'Settings → Apps → Autostart'),
        ('Battery saver: No restrictions', 'App info → Battery saver'),
        ('Lock in recent apps', 'Open recents, long-press, tap the lock'),
      ]);
    }
    if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) {
      return const BatteryGuide('Oppo', 'Oppo closes background apps to save battery.', [
        ('Allow auto-launch', 'Settings → Apps → Auto launch'),
        ('Allow background activity', 'App info → Battery usage'),
        ('Lock in recent apps', 'Open recents, tap the menu, choose Lock'),
      ]);
    }
    if (m.contains('vivo') || m.contains('iqoo')) {
      return const BatteryGuide('Vivo', 'Vivo closes background apps to save battery.', [
        ('Allow autostart', 'iManager → App manager → Autostart'),
        ('Allow high background power use', 'Settings → Battery → Background power'),
        ('Lock in recent apps', 'Open recents, pull the app card down'),
      ]);
    }
    if (m.contains('infinix') || m.contains('tecno') || m.contains('itel')) {
      return BatteryGuide(
        m.contains('tecno') ? 'Tecno' : 'Infinix',
        'This phone closes background apps to save battery.',
        const [
          ('Allow autostart', 'Phone Master → Autostart'),
          ('Battery: No restrictions', 'App info → Battery'),
          ('Lock in recent apps', 'Open recents, tap the lock'),
        ],
      );
    }
    if (m.contains('samsung')) {
      return const BatteryGuide('Samsung', 'Samsung can put unused apps to sleep.', [
        ('Never sleeping apps', 'Settings → Battery → Background limits'),
        ('Battery: Unrestricted', 'App info → Battery'),
        ('Lock in recent apps', 'Open recents, tap the icon, Keep open'),
      ]);
    }
    return const BatteryGuide('This phone', 'Android can close background apps to save battery.', [
      ('Allow background activity', 'Settings → Apps → PaidCheck → Battery'),
      ('Battery: No restrictions', 'App info → Battery'),
      ('Lock in recent apps', 'Open recents and lock PaidCheck if you can'),
    ]);
  }
}

class BatteryScreen extends StatelessWidget {
  final BatteryGuide guide;
  final bool detected;
  final List<bool> done;
  final VoidCallback onBack;
  final ValueChanged<int> onToggle;
  final VoidCallback onOpenSettings;
  final VoidCallback onContinue;

  const BatteryScreen({
    super.key,
    required this.guide,
    required this.detected,
    required this.done,
    required this.onBack,
    required this.onToggle,
    required this.onOpenSettings,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      onBack: onBack,
      actions: [
        AppButton(label: 'Open battery settings', onPressed: onOpenSettings),
        AppButton(
          label: done.every((d) => d) ? 'Continue' : "I've done all three",
          kind: AppButtonKind.ghost,
          onPressed: onContinue,
        ),
      ],
      children: [
        if (detected)
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip.neutral('${guide.brand} phone detected', icon: LucideIcons.smartphone),
          ),
        const SizedBox(height: 10),
        Text('Keep PaidCheck running', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          '${guide.reason} Three quick changes stop missed payments.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ListGroup(
          children: [
            for (var i = 0; i < guide.steps.length; i++)
              ListRow(
                lead: RowLead.icon(
                  i == 2 ? LucideIcons.lock : LucideIcons.batteryCharging,
                  color: AppColors.textSecondary,
                ),
                title: guide.steps[i].$1,
                subtitle: guide.steps[i].$2,
                trailing: done[i]
                    ? Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.verified,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(LucideIcons.check, size: 14, color: Colors.white),
                      )
                    : const StatusChip(
                        label: 'To do',
                        color: AppColors.multiple,
                        tint: AppColors.multipleTint,
                      ),
                onTap: () => onToggle(i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const NoteBanner(
          'If PaidCheck stops listening, the home screen will warn you straight away.',
        ),
      ],
    );
  }
}

// ───────── O9 · Business phone setup ─────────

class BusinessPhoneScreen extends StatelessWidget {
  final List<bool> checked;
  final VoidCallback onBack;
  final ValueChanged<int> onToggle;
  final VoidCallback onContinue;

  const BusinessPhoneScreen({
    super.key,
    required this.checked,
    required this.onBack,
    required this.onToggle,
    required this.onContinue,
  });

  static const _items = [
    ('App-lock wallet & bank apps', "Use your phone's App lock"),
    ('Hide sensitive notification content', 'Notifications → Lock screen'),
    ('Use this phone for shop WhatsApp', 'Recommended'),
  ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      onBack: onBack,
      actions: [AppButton(label: 'Continue', onPressed: onContinue)],
      children: [
        Text('Set up the business phone', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          'So your assistant can check payments without ever seeing your money.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ListGroup(
          children: [
            for (var i = 0; i < _items.length; i++)
              ListRow(
                title: _items[i].$1,
                subtitle: _items[i].$2,
                trailing: AppCheckbox(value: checked[i], onChanged: (_) => onToggle(i)),
                onTap: () => onToggle(i),
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const NoteBanner(
          'Your assistant shares screenshots into PaidCheck. They never open your wallet or see your balance.',
          icon: LucideIcons.shieldCheck,
          tone: NoteTone.success,
        ),
      ],
    );
  }
}

// ───────── O11 · You're all set ─────────

class AllSetScreen extends StatelessWidget {
  final bool listening;
  final int walletApps;
  final int batteryDone;
  final int batteryTotal;
  final int startedAt;
  final VoidCallback onFinish;

  const AllSetScreen({
    super.key,
    required this.listening,
    required this.walletApps,
    required this.batteryDone,
    required this.batteryTotal,
    required this.startedAt,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final clock = formatClock(startedAt);
    final batteryOk = batteryDone >= batteryTotal;

    return ScreenFrame(
      background: AppColors.surface,
      crossAxis: CrossAxisAlignment.center,
      actions: [AppButton(label: 'Check your first screenshot', onPressed: onFinish)],
      children: [
        const SizedBox(height: 24),
        Container(
          width: 88,
          height: 88,
          decoration: const BoxDecoration(color: AppColors.verifiedTint, shape: BoxShape.circle),
          child: const Icon(LucideIcons.check, size: 40, color: AppColors.verified),
        ),
        const SizedBox(height: 22),
        Text("You're all set", style: AppText.display),
        const SizedBox(height: 8),
        Text(
          listening ? 'Listening since today, $clock.' : 'Turn on notification access to start listening.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 22),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            children: [
              KvRow('Listening', listening ? 'On' : 'Off',
                  valueColor: listening ? AppColors.verified : AppColors.none),
              KvRow('Wallet apps', '$walletApps ${walletApps == 1 ? 'app' : 'apps'}'),
              const KvRow('Owner PIN', 'Set'),
              KvRow(
                'Battery setup',
                batteryOk ? 'Done' : '$batteryDone of $batteryTotal done',
                valueColor: batteryOk ? AppColors.verified : AppColors.multiple,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NoteBanner("Payments from before $clock will show as 'Sent before setup'."),
        const SizedBox(height: 8),
        const NoteBanner(
          'In the share menu, long-press PaidCheck and tap Pin.',
          icon: LucideIcons.share2,
        ),
      ],
    );
  }
}
