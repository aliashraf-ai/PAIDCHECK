import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';

/// Labelled text field with trailing pencil, normal and error states.
/// [emphasis] makes the value large (used for Amount).
class AppField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? errorText;
  final bool emphasis;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;
  final ValueChanged<String>? onChanged;
  final String? prefix;

  const AppField({
    this.prefix,
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.errorText,
    this.emphasis = false,
    this.keyboardType,
    this.formatters,
    this.capitalization = TextCapitalization.none,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final borderColor = hasError ? AppColors.none : AppColors.border;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.field),
      borderSide: BorderSide(color: borderColor, width: hasError ? 1.5 : 1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
        ),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          textCapitalization: capitalization,
          cursorColor: AppColors.ink900,
          style: emphasis
              ? AppText.h1.copyWith(fontWeight: FontWeight.w800)
              : AppText.bodyMedium,
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefix,
            prefixStyle: emphasis
                ? AppText.h1.copyWith(fontWeight: FontWeight.w800)
                : AppText.bodyMedium,
            hintStyle: AppText.body.copyWith(color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: emphasis ? 18 : 15,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.field),
              borderSide: BorderSide(
                color: hasError ? AppColors.none : AppColors.ink900,
                width: 1.5,
              ),
            ),
            suffixIcon: Icon(
              LucideIcons.pencil,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.triangleAlert,
                  size: 14,
                  color: AppColors.none,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    errorText!,
                    style: AppText.small.copyWith(color: AppColors.none),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
