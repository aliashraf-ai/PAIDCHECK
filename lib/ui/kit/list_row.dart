import 'package:flutter/material.dart';

import 'tokens.dart';

/// Circle lead: an icon on a tint, or two-letter initials on `bg/subtle`.
class RowLead extends StatelessWidget {
  final IconData? icon;
  final String? initials;
  final Color color;
  final Color tint;
  final double size;

  const RowLead.icon(
    this.icon, {
    super.key,
    this.color = AppColors.textSecondary,
    this.tint = AppColors.subtle,
    this.size = 40,
  }) : initials = null;

  const RowLead.initials(
    this.initials, {
    super.key,
    this.size = 40,
  })  : icon = null,
        color = AppColors.textPrimary,
        tint = AppColors.subtle;

  /// "Ayesha Khan" → "AK".
  static String initialsOf(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
      child: icon != null
          ? Icon(icon, size: size * 0.45, color: color)
          : Text(
              initials!,
              style: AppText.smallMedium.copyWith(color: color),
            ),
    );
  }
}

/// One row inside a grouped list card.
class ListRow extends StatelessWidget {
  final Widget? lead;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dim;
  final EdgeInsetsGeometry padding;

  const ListRow({
    super.key,
    this.lead,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.dim = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: padding,
      child: Row(
        children: [
          if (lead != null) ...[lead!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.bodyMedium.copyWith(
                    color: dim ? AppColors.textTertiary : AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppText.small.copyWith(
                      color: dim
                          ? AppColors.textTertiary
                          : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// White card holding rows separated by hairlines.
class ListGroup extends StatelessWidget {
  final List<Widget> children;

  const ListGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(const Divider());
      items.add(children[i]);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: items),
      ),
    );
  }
}
