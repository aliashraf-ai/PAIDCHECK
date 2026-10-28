import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../kit/kit.dart';
import '../onboarding/onboarding_screens.dart' show SplashScreen;
import 'check_flow_screen.dart';

/// Root of the share task (route `/share-check`, PRD §8.1). Opens straight on
/// the check flow and never shows Home; every way out ends the task so the
/// person lands back in the WhatsApp chat.
class ShareCheckRoot extends ConsumerWidget {
  const ShareCheckRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void leave() => ref.read(shareHostProvider).finish();
    return ref.watch(settingsProvider).when(
          loading: () => const SplashScreen(),
          error: (_, _) => _SetUpFirst(onClose: leave),
          data: (s) => s.onboardingComplete
              ? CheckFlowScreen(source: (src) => src.shared(), onFinish: leave)
              : _SetUpFirst(onClose: leave),
        );
  }
}

class _SetUpFirst extends StatelessWidget {
  final VoidCallback onClose;

  const _SetUpFirst({required this.onClose});

  @override
  Widget build(BuildContext context) => ScreenFrame(
        title: 'PaidCheck',
        actions: [AppButton(label: 'Close', onPressed: onClose)],
        children: [
          const SizedBox(height: 40),
          Text('Finish setting up PaidCheck first', style: AppText.h2),
          const SizedBox(height: 8),
          Text(
            'Open PaidCheck once and finish setup, then share the screenshot again.',
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      );
}
