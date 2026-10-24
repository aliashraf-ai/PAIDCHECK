import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';

/// Custom top bar used instead of Material's AppBar: optional back arrow,
/// left-aligned title, optional trailing widget.
class AppBarRow extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool large;

  const AppBarRow({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
      child: SizedBox(
        height: AppSpacing.minTouch,
        child: Row(
          children: [
            if (onBack != null)
              IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                icon: const Icon(LucideIcons.arrowLeft, size: 22),
                color: AppColors.ink900,
              )
            else
              const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: large ? AppText.h1 : AppText.title,
              ),
            ),
            ?trailing,
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

/// Round outlined icon button, e.g. the notification bell on Home.
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color background;

  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.background = AppColors.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: AppSpacing.minTouch,
            height: AppSpacing.minTouch,
            child: Icon(icon, size: 20, color: AppColors.ink900),
          ),
        ),
      ),
    );
  }
}
