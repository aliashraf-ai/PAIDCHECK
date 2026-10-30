/// Onboarding pages O1-O3: splash, welcome and how it works.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';
import 'onboarding_widgets.dart';

// ───────── O1 · Splash ─────────

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      background: AppColors.ink900,
      light: false,
      crossAxis: CrossAxisAlignment.center,
      note: 'Your payment data stays on this phone',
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
              mini(
                LucideIcons.wallet,
                'Wallet app · now',
                'You received Rs 2,500 from Ayesha Khan',
              ),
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
    ('Share the screenshot', "From WhatsApp, share the buyer's payment screenshot to PaidCheck."),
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
          'Your balance is never read, and your payments are never uploaded.',
          icon: LucideIcons.eyeOff,
        ),
      ],
    );
  }
}
