import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';
import 'core/rules_validator.dart';
import 'ui/kit/tokens.dart';
import 'ui/onboarding/onboarding_flow.dart';
import 'ui/onboarding/onboarding_screens.dart' show SplashScreen;
import 'ui/shell/app_shell.dart';

export 'app_providers.dart' show databaseProvider;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge is enforced on Android 16 (targetSdk 36); draw behind the bars.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Rule files must have the expected shape before anything uses them (D4).
  final rules = await RulesValidator.validateRules();
  assert(rules.isValid, 'Rule files failed validation');

  runApp(const ProviderScope(child: PaidCheckApp()));
}

class PaidCheckApp extends StatelessWidget {
  const PaidCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PaidCheck',
      theme: buildAppTheme(),
      home: const _AppRoot(),
    );
  }
}

/// Onboarding until it has been completed once, then the main shell.
class _AppRoot extends ConsumerWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return settings.when(
      loading: () => const SplashScreen(),
      error: (_, _) => const OnboardingFlow(),
      data: (s) => s.onboardingComplete ? const AppShell() : const OnboardingFlow(),
    );
  }
}
