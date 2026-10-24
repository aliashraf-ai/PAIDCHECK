import 'package:flutter/material.dart';

import 'tokens.dart';

/// "DEMO · sample data · Exit demo" — visible on every demo screen (§10.5).
class DemoBanner extends StatelessWidget {
  final VoidCallback onExit;

  const DemoBanner({super.key, required this.onExit});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.goldTint,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Row(
              children: [
                Text(
                  'DEMO',
                  style: AppText.overline.copyWith(color: AppColors.ink900),
                ),
                Text(
                  '  ·  sample data',
                  style: AppText.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
                const Spacer(),
                InkWell(
                  onTap: onExit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Exit demo',
                      style: AppText.caption.copyWith(
                        color: AppColors.ink900,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
