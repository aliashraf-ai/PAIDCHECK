import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';

enum NoteTone { neutral, warning, danger, success }

/// Inline note: icon + one short sentence (§10.2).
class NoteBanner extends StatelessWidget {
  final String text;
  final IconData icon;
  final NoteTone tone;

  const NoteBanner(
    this.text, {
    super.key,
    this.icon = LucideIcons.info,
    this.tone = NoteTone.neutral,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, iconColor) = switch (tone) {
      NoteTone.neutral => (
          AppColors.subtle,
          AppColors.textSecondary,
          AppColors.textTertiary,
        ),
      NoteTone.warning => (
          AppColors.multipleTint,
          AppColors.textPrimary,
          AppColors.multiple,
        ),
      NoteTone.danger => (
          AppColors.noneTint,
          AppColors.none,
          AppColors.none,
        ),
      NoteTone.success => (
          AppColors.verifiedTint,
          AppColors.textSecondary,
          AppColors.verified,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.small.copyWith(color: fg))),
        ],
      ),
    );
  }
}
