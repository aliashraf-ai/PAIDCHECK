import 'package:flutter/material.dart';

import 'tokens.dart';

enum AppButtonKind {
  primary,
  secondary,
  danger,
  ghost,

  /// White button for dark surfaces (Home "Check a payment" card).
  light,
}

/// Full-width, 54 dp button (§10.4). Gives a barely-there press response
/// instead of relying on ripples alone.
class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final IconData? icon;
  final bool expand;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.icon,
    this.expand = true,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _down = false;

  ({Color bg, Color fg, BorderSide? side}) get _look => switch (widget.kind) {
        AppButtonKind.primary => (
            bg: AppColors.ink900,
            fg: AppColors.textOnDark,
            side: null,
          ),
        AppButtonKind.secondary => (
            bg: AppColors.surface,
            fg: AppColors.ink900,
            side: const BorderSide(color: AppColors.border),
          ),
        AppButtonKind.danger => (
            bg: AppColors.noneTint,
            fg: AppColors.none,
            side: null,
          ),
        AppButtonKind.ghost => (
            bg: Colors.transparent,
            fg: AppColors.ink900,
            side: null,
          ),
        AppButtonKind.light => (
            bg: AppColors.surface,
            fg: AppColors.ink900,
            side: null,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final look = _look;
    final enabled = widget.onPressed != null;
    final ghost = widget.kind == AppButtonKind.ghost;
    final radius = BorderRadius.circular(AppRadii.button);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: look.fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: AppText.button.copyWith(color: look.fg),
          ),
        ),
      ],
    );

    final button = AnimatedScale(
      scale: _down && enabled ? 0.98 : 1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: look.bg,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: look.side ?? BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onPressed,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: ghost ? AppSpacing.minTouch : AppSpacing.buttonHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Center(widthFactor: 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );

    return widget.expand
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
