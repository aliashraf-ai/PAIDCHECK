/// Onboarding pages O4-O5: who built it, and the disclosure that comes before consent.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_links.dart';
import '../kit/kit.dart';
import 'onboarding_widgets.dart';

// ───────── O4 · Who built this ─────────

class WhoBuiltScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;

  const WhoBuiltScreen({super.key, required this.onBack, required this.onNext});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await openLink(url);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("This link isn't published yet.")));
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
            _linkRow(
              context,
              LucideIcons.circlePlay,
              'Watch the 1-minute demo',
              'A fake screenshot, caught live',
              AppLinks.demoVideo,
            ),
            _linkRow(
              context,
              LucideIcons.code,
              'The notification filter is open',
              'Check what PaidCheck reads',
              AppLinks.sourceCode,
            ),
            _linkRow(
              context,
              LucideIcons.user,
              'Ali on LinkedIn',
              'Real name, real person',
              AppLinks.linkedIn,
            ),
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
          'Uploads your payments — they all stay on this phone',
        ]),
      ],
    );
  }
}
