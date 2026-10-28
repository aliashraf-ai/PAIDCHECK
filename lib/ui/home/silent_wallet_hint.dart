import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../kit/kit.dart';

/// "No payments from JazzCash for 3 days": a wallet that posted before has
/// gone quiet. Often just a slow week, sometimes its notifications were
/// switched off, so it is a hint and not an alarm.
class SilentWalletHint extends ConsumerWidget {
  const SilentWalletHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final silent = ref.watch(silentWalletsProvider);
    if (silent.isEmpty) return const SizedBox.shrink();

    final apps = ref.watch(walletAppsProvider).value ?? const [];
    String nameOf(String package) {
      for (final a in apps) {
        if (a.package == package) return a.name;
      }
      return 'A wallet app';
    }

    final names = silent.map((w) => nameOf(w.package)).toSet().toList();
    final who = names.length == 1 ? names.single : names.join(' and ');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: NoteBanner(
        'No payments from $who for 3 days or more. If that is not normal, check that '
        "its notifications are still switched on.",
        icon: LucideIcons.bellOff,
        tone: NoteTone.warning,
      ),
    );
  }
}
