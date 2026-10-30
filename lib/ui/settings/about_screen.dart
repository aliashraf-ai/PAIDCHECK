import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_links.dart';
import '../../state/providers.dart';
import '../kit/kit.dart';
import '../onboarding/onboarding_widgets.dart';
import 'privacy_data_screen.dart';
import 'settings_actions.dart';

/// What actually leaves the phone, in one sentence (PRD 13.3, docs/privacy_policy.md).
/// Kept next to [privacyPromise] so the two stay in step.
const licenseServerNote =
    'Only if you use a license key or the free-check count: the key, a random app ID and a '
    'scrambled phone ID go to the license server. Payments, names, amounts and screenshots never do.';

/// About (S7): the app, its version, who built it, and what goes online.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).asData?.value ?? '';
    const chevron = Icon(LucideIcons.chevronRight, size: 18, color: AppColors.textTertiary);

    Future<void> open(String url, String missing) async {
      final ok = await openLink(url);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(missing)));
      }
    }

    return ScreenFrame(
      title: 'About',
      onBack: () => Navigator.of(context).maybePop(),
      children: [
        const SizedBox(height: 8),
        const Center(
          child: LogoTile(background: AppColors.ink900, foreground: Colors.white),
        ),
        const SizedBox(height: 14),
        Center(child: Text('PaidCheck', style: AppText.h1)),
        const SizedBox(height: 4),
        Center(
          child: Text(
            version.isEmpty ? 'Version unknown' : 'Version $version',
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Built by Ali Ashraf Khokhar, a software engineering student, for Pakistani home sellers.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ListGroup(
          children: [
            ListRow(
              title: 'Privacy policy',
              trailing: chevron,
              onTap: () => openPrivacyPolicy(context),
            ),
            ListRow(
              title: 'Source code',
              subtitle: 'See exactly what PaidCheck reads',
              trailing: chevron,
              onTap: () => open(AppLinks.sourceCode, "The source code link isn't published yet."),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const NoteBanner(privacyPromise, icon: LucideIcons.eyeOff),
        const SizedBox(height: 10),
        const NoteBanner(licenseServerNote, icon: LucideIcons.shieldCheck),
      ],
    );
  }
}
