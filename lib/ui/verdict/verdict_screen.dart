import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../bridge/host_port.dart';
import '../kit/kit.dart';
import '../view_models.dart';
import 'verdict_actions.dart';
import 'verdict_body.dart';

/// One screen for all seven verdicts (+ variants). Copy comes from
/// [VerdictStyle] and PRD §9.1; this widget only lays it out and reports
/// which button was pressed.
///
/// The window is `FLAG_SECURE` while this screen is up, and there is no share
/// or export action anywhere on it (PRD §10.2 item 5).
class VerdictScreen extends StatelessWidget {
  final VerdictScreenData data;
  final ValueChanged<VerdictAction> onAction;

  /// "Edit details" link under the actions' body; null hides it.
  final VoidCallback? onEditDetails;
  final String editLabel;

  /// "Dismiss this check": takes it out of Needs attention (it stays in
  /// History). Only given when a check is reopened from Needs attention, so a
  /// fresh verdict keeps the exact PRD actions. Null hides it.
  final VoidCallback? onDismiss;

  /// "Investigate with agent"; null hides it (only open checks get it).
  final VoidCallback? onInvestigate;

  final ScreenSecurity security;

  const VerdictScreen({
    super.key,
    required this.data,
    required this.onAction,
    this.onEditDetails,
    this.editLabel = 'Edit details',
    this.onDismiss,
    this.onInvestigate,
    this.security = const ChannelHost(),
  });

  @override
  Widget build(BuildContext context) {
    final style = VerdictStyle.of(
      data.state,
      amount: formatRs(data.amountPaisa),
      mismatch: data.mismatch,
      holdDispatch: data.holdDispatch,
      gap: data.gap,
      linked: data.linked,
      nameMissing: data.nameMissing,
    );

    return SecureScope(
      security: security,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onAction(VerdictAction.notNow);
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: Scaffold(
            backgroundColor: AppColors.canvas,
            body: Column(
              children: [
                VerdictHero(
                  style: style,
                  caption: 'Check #${data.checkId} · ${formatClock(data.checkedAt)}',
                  onClose: () => onAction(VerdictAction.notNow),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      16,
                      AppSpacing.screen,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (onInvestigate != null) ...[
                          OutlinedButton.icon(
                            onPressed: onInvestigate,
                            icon: const Icon(LucideIcons.search, size: 18),
                            label: const Text('Investigate with agent'),
                          ),
                          const SizedBox(height: 12),
                        ],
                        ...verdictBody(data),
                        if (onEditDetails != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: onEditDetails,
                              icon: const Icon(LucideIcons.pencil, size: 16),
                              label: Text(editLabel),
                            ),
                          ),
                        if (onDismiss != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: onDismiss,
                              style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
                              icon: const Icon(LucideIcons.x, size: 16),
                              label: const Text('Dismiss this check'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                VerdictActionBar(
                  actions: verdictActions(data, onAction),
                  bottomInset: MediaQuery.paddingOf(context).bottom,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
