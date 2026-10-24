import 'package:flutter/material.dart';

import 'tokens.dart';

/// White card: radius 16, 1 px border, soft shadow (§10.4).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final bool shadow;
  final BorderSide? side;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.shadow = true,
    this.side,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadow ? AppShadows.card : null,
      ),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: side ?? const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Small uppercase label above card content ("PAYMENT FOUND").
class Overline extends StatelessWidget {
  final String text;
  final Color color;

  const Overline(this.text, {super.key, this.color = AppColors.textTertiary});

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: AppText.overline.copyWith(color: color),
      );
}
